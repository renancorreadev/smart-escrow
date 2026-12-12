// Valida os diagramas de docs/architecture sem serviço externo e grava validation/validation-report.md.
// Uso: node validate.mjs <pasta docs/architecture>   (npm run check usa "..", a pasta acima de tooling/)
//
// BPMN: parser (bpmn-moddle, sem DOCTYPE/ENTITY), BPMN DI completo e bpmnlint (recommended).
// DMN: parser (dmn-moddle). DBML: @dbml/core. Mermaid (.mmd e blocos ```mermaid em .md): mermaid.parse.
// PlantUML: só com PLANTUML_URL (servidor local da stack, ex.: http://plantuml:8080); sem ele, NOT RUN.
// Structurizr DSL: NOT RUN aqui (use o structurizr-cli da stack). Em todos: nada de include remoto nem
// renderizador público. Resultado: PASS, FAIL, NOT RUN (com motivo). Sai com 1 se houver FAIL.
import { readdir, readFile, writeFile, mkdir } from 'node:fs/promises';
import { join, relative, extname, resolve } from 'node:path';
import { JSDOM } from 'jsdom';

const root = resolve(process.argv[2] ?? '..');
const SKIP = new Set(['node_modules', 'tooling', 'generated', '.git']);
const PUBLIC_RENDERERS = /\b(kroki\.io|plantuml\.com|planttext\.com|mermaid\.ink|mermaid\.live|structurizr\.com\/(?!dsl\b))/i;
const REMOTE_INCLUDE = /^\s*(!include(url|sub)?\s+https?:|!includeurl\b|!include\s+<https?:)/im;

const results = [];
const add = (file, tool, status, detail = '') => results.push({ file: relative(root, file), tool, status, detail });

async function walk(dir) {
  const out = [];
  for (const e of await readdir(dir, { withFileTypes: true })) {
    if (SKIP.has(e.name) || e.name.startsWith('.')) continue;
    const p = join(dir, e.name);
    if (e.isDirectory()) out.push(...(await walk(p)));
    else out.push(p);
  }
  return out;
}

// ---------------------------------------------------------------- BPMN
async function bpmn(file, xml) {
  if (/<!DOCTYPE|<!ENTITY/i.test(xml)) return add(file, 'bpmn-moddle', 'FAIL', 'DOCTYPE/ENTITY não é aceito');
  const { BpmnModdle } = await import('bpmn-moddle');
  let parsed;
  try {
    parsed = await new BpmnModdle().fromXML(xml);
  } catch (e) {
    return add(file, 'bpmn-moddle', 'FAIL', e.message.split('\n')[0]);
  }
  const warnings = parsed.warnings.map((w) => w.message.split('\n')[0]);
  add(file, 'bpmn-moddle', warnings.length ? 'FAIL' : 'PASS', warnings.slice(0, 3).join('; '));

  // DI: todo nó e fluxo do processo precisa de forma/aresta no diagrama
  const defs = parsed.rootElement;
  const drawn = new Set();
  for (const d of defs.diagrams ?? []) for (const el of d.plane?.planeElement ?? []) if (el.bpmnElement) drawn.add(el.bpmnElement.id);
  const missing = [];
  const visit = (container) => {
    for (const el of container.flowElements ?? []) {
      if (!drawn.has(el.id)) missing.push(el.id);
      if (el.flowElements) visit(el);
    }
    for (const lane of container.laneSets?.flatMap((s) => s.lanes ?? []) ?? []) if (!drawn.has(lane.id)) missing.push(lane.id);
  };
  for (const re of defs.rootElements ?? []) {
    if (re.$type === 'bpmn:Process') visit(re);
    if (re.$type === 'bpmn:Collaboration') {
      for (const p of re.participants ?? []) if (!drawn.has(p.id)) missing.push(p.id);
      for (const m of re.messageFlows ?? []) if (!drawn.has(m.id)) missing.push(m.id);
    }
  }
  if (!defs.diagrams?.length) add(file, 'BPMN DI', 'FAIL', 'sem BPMNDiagram: gere o layout antes');
  else add(file, 'BPMN DI', missing.length ? 'FAIL' : 'PASS', missing.length ? `sem DI: ${missing.slice(0, 8).join(', ')}` : '');

  // bpmnlint com a configuração da pasta tooling
  try {
    const { Linter } = await import('bpmnlint');
    const NodeResolver = (await import('bpmnlint/lib/resolver/node-resolver.js')).default;
    const config = JSON.parse(await readFile(new URL('./.bpmnlintrc', import.meta.url), 'utf8'));
    const report = await new Linter({ config, resolver: new NodeResolver() }).lint(defs);
    const errors = [];
    const warns = [];
    for (const [rule, items] of Object.entries(report)) {
      for (const i of items) (i.category === 'error' ? errors : warns).push(`${rule}: ${i.id ?? ''} ${i.message}`);
    }
    add(file, 'bpmnlint', errors.length ? 'FAIL' : 'PASS',
      [...errors, ...warns.map((w) => `aviso ${w}`)].slice(0, 5).join('; '));
  } catch (e) {
    add(file, 'bpmnlint', 'NOT RUN', `bpmnlint indisponível: ${e.message.split('\n')[0]}`);
  }
}

// ---------------------------------------------------------------- DMN
async function dmn(file, xml) {
  if (/<!DOCTYPE|<!ENTITY/i.test(xml)) return add(file, 'dmn-moddle', 'FAIL', 'DOCTYPE/ENTITY não é aceito');
  const { DmnModdle } = await import('dmn-moddle');
  try {
    const { warnings } = await new DmnModdle().fromXML(xml, 'dmn:Definitions');
    add(file, 'dmn-moddle', warnings.length ? 'FAIL' : 'PASS', warnings.map((w) => w.message.split('\n')[0]).slice(0, 3).join('; '));
  } catch (e) {
    add(file, 'dmn-moddle', 'FAIL', e.message.split('\n')[0]);
  }
}

// ---------------------------------------------------------------- DBML
async function dbml(file, text) {
  const { Parser } = await import('@dbml/core');
  try {
    const db = Parser.parse(text, 'dbmlv2');
    const tables = db.schemas.reduce((n, s) => n + s.tables.length, 0);
    add(file, '@dbml/core', 'PASS', `${tables} tabelas`);
  } catch (e) {
    const diag = e.diags?.[0];
    add(file, '@dbml/core', 'FAIL', diag ? `linha ${diag.location?.start?.line}: ${diag.message}` : String(e.message ?? e));
  }
}

// ---------------------------------------------------------------- Mermaid
let mermaid;
async function mermaidParse(file, text, label) {
  if (!mermaid) {
    const dom = new JSDOM('<!doctype html><html><body></body></html>');
    globalThis.window = dom.window;
    globalThis.document = dom.window.document;
    globalThis.DOMParser = dom.window.DOMParser;
    globalThis.Element = dom.window.Element;
    globalThis.HTMLElement = dom.window.HTMLElement;
    mermaid = (await import('mermaid')).default;
    mermaid.initialize({ startOnLoad: false, securityLevel: 'strict' });
  }
  try {
    const r = await mermaid.parse(text);
    add(file, `mermaid${label}`, 'PASS', r?.diagramType ?? '');
  } catch (e) {
    add(file, `mermaid${label}`, 'FAIL', String(e.message ?? e).split('\n').slice(0, 2).join(' '));
  }
}

// ---------------------------------------------------------------- PlantUML (servidor local)
async function plantuml(file, text) {
  const url = process.env.PLANTUML_URL;
  if (!url) return add(file, 'plantuml', 'NOT RUN', 'defina PLANTUML_URL (atalho "plantuml" da stack: http://plantuml:8080)');
  if (!/^http:\/\/(plantuml|localhost|127\.0\.0\.1)(:\d+)?\/?$/.test(url)) {
    return add(file, 'plantuml', 'NOT RUN', 'PLANTUML_URL tem que ser o servidor local (plantuml, localhost)');
  }
  try {
    const res = await fetch(url.replace(/\/$/, '') + '/svg', { method: 'POST', body: text, headers: { 'content-type': 'text/plain' } });
    const err = res.headers.get('x-plantuml-diagram-error');
    add(file, 'plantuml', res.ok && !err ? 'PASS' : 'FAIL', err ? `linha ${res.headers.get('x-plantuml-diagram-error-line')}: ${err}` : res.ok ? '' : `HTTP ${res.status}`);
  } catch (e) {
    add(file, 'plantuml', 'NOT RUN', `servidor fora do ar: ${e.message}`);
  }
}

// ---------------------------------------------------------------- execução
const files = await walk(root);
for (const file of files) {
  const ext = extname(file).toLowerCase();
  if (!['.bpmn', '.dmn', '.dbml', '.mmd', '.md', '.puml', '.plantuml', '.dsl'].includes(ext)) continue;
  const text = await readFile(file, 'utf8');
  if (PUBLIC_RENDERERS.test(text)) add(file, 'política', 'FAIL', 'cita renderizador público (kroki, plantuml.com, mermaid.ink…)');
  if (REMOTE_INCLUDE.test(text) || (ext === '.dsl' && /!include\s+https?:/i.test(text))) add(file, 'política', 'FAIL', 'include remoto');
  if (ext === '.bpmn') await bpmn(file, text);
  else if (ext === '.dmn') await dmn(file, text);
  else if (ext === '.dbml') await dbml(file, text);
  else if (ext === '.mmd') await mermaidParse(file, text, '');
  else if (ext === '.puml' || ext === '.plantuml') await plantuml(file, text);
  else if (ext === '.dsl') add(file, 'structurizr', 'NOT RUN', 'validar com o structurizr-cli da stack (architecture-diagrams-as-code)');
  else if (ext === '.md' && !relative(root, file).startsWith('validation')) {
    const blocks = [...text.matchAll(/```mermaid\n([\s\S]*?)```/g)];
    for (const [i, b] of blocks.entries()) await mermaidParse(file, b[1], ` (bloco ${i + 1})`);
  }
}

const count = (s) => results.filter((r) => r.status === s).length;
const stamp = new Date().toISOString();
const esc = (s) => String(s).replace(/\|/g, '\\|').replace(/\n/g, ' ');
const md = [
  '# Relatório de validação dos diagramas',
  '',
  `Gerado por \`docs/architecture/tooling/validate.mjs\` em ${stamp}. PASS = a ferramenta rodou e não achou erro`,
  '(não prova correção de negócio). NOT RUN = não rodou, com o motivo. Revisão humana continua necessária.',
  '',
  `Resumo: ${count('PASS')} PASS, ${count('FAIL')} FAIL, ${count('NOT RUN')} NOT RUN.`,
  '',
  '| Arquivo | Ferramenta | Resultado | Detalhe |',
  '| --- | --- | --- | --- |',
  ...results.map((r) => `| ${esc(r.file)} | ${esc(r.tool)} | ${r.status} | ${esc(r.detail)} |`),
  '',
].join('\n');
await mkdir(join(root, 'validation'), { recursive: true });
await writeFile(join(root, 'validation', 'validation-report.md'), md);
for (const r of results) console.log(`${r.status.padEnd(7)} ${r.tool.padEnd(22)} ${r.file}${r.detail ? '  ' + r.detail : ''}`);
console.log(`\n${count('PASS')} PASS, ${count('FAIL')} FAIL, ${count('NOT RUN')} NOT RUN → validation/validation-report.md`);
process.exit(count('FAIL') ? 1 : 0);
