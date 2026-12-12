// Simulator state in a JSON file on the volume (the real bank is external; here surviving a restart is enough).
import { existsSync, readFileSync, renameSync, writeFileSync } from "node:fs";

const EMPTY = {
  charges: {}, // chargeId -> cobranca Pix
  receipts: {}, // e2eId -> Pix received in the pooled account
  conciliations: {}, // e2eId -> escrow it funded (one Pix funds one deal)
  payouts: {}, // payoutId (outcome eventId) -> outgoing Pix
  webhooks: [], // webhook outbox for the escrow-api
  idempotency: {}, // Idempotency-Key -> { bodyHash, response }
  failures: { payout: 0 }, // failures injected by /sim/failures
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
