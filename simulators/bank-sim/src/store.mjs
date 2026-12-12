// Estado do simulador num arquivo JSON do volume (o banco real e externo; aqui basta sobreviver a restart).
import { existsSync, readFileSync, renameSync, writeFileSync } from "node:fs";

const EMPTY = {
  charges: {}, // chargeId -> cobranca Pix
  receipts: {}, // e2eId -> Pix recebido na conta bolsao
  conciliations: {}, // e2eId -> escrow que ele financiou (um Pix financia uma negociacao)
  payouts: {}, // payoutId (eventId do desfecho) -> Pix de saida
  webhooks: [], // outbox de webhooks para a escrow-api
  idempotency: {}, // Idempotency-Key -> { bodyHash, response }
  failures: { payout: 0 }, // falhas injetadas pelo /sim/failures
};

export class Store {
  constructor(path) {
    this.path = path;
    this.state = existsSync(path) ? { ...EMPTY, ...JSON.parse(readFileSync(path, "utf8")) } : structuredClone(EMPTY);
  }

  /** Grava de forma atomica (arquivo temporario + rename). */
  save() {
    const tmp = `${this.path}.tmp`;
    writeFileSync(tmp, JSON.stringify(this.state, null, 2));
    renameSync(tmp, this.path);
  }

  /** Reais congelados na conta bolsao: Pix recebidos e ainda nao devolvidos nem pagos (D115). */
  frozenCents() {
    const received = Object.values(this.state.receipts)
      .filter((r) => r.status !== "RETURNED")
      .reduce((sum, r) => sum + r.amountCents, 0);
    const paidOut = Object.values(this.state.payouts)
      .filter((p) => p.status === "CONFIRMED")
      .reduce((sum, p) => sum + p.amountCents + (p.feeCents ?? 0), 0);
    return received - paidOut;
  }
}
