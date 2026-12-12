// Prova de conciliacao tipada (D114): mensagem EIP-712 assinada pelo "sistema de conciliacao do banco".
// O signer-service confere dominio, finalidade, escrow, valor, id do Pix (uso unico) e validade antes de assinar
// como BRL_MINTER.
import { keccak256, toBytes } from "viem";

export const PURPOSE_FUND_PAYMENT = keccak256(toBytes("FUND_PAYMENT"));
export const PROOF_TTL_SECONDS = 600;

/** O BRL tem 6 casas: 1 centavo = 10^4 unidades. */
export const centsToUnits = (cents) => BigInt(cents) * 10_000n;

export const proofTypes = {
  ConciliationProof: [
    { name: "purpose", type: "bytes32" },
    { name: "escrow", type: "address" },
    { name: "amount", type: "uint256" },
    { name: "pixId", type: "bytes32" },
    { name: "issuedAt", type: "uint64" },
    { name: "expiresAt", type: "uint64" },
  ],
};

export function proofDomain(chainId, brlToken) {
  return { name: "SmartEscrow Conciliation", version: "1", chainId, verifyingContract: brlToken };
}

/** Monta a mensagem; o id end-to-end do Pix vai como hash (nao expoe o identificador bancario). */
export function buildProof({ escrow, amountCents, e2eId, now = Math.floor(Date.now() / 1000) }) {
  return {
    purpose: PURPOSE_FUND_PAYMENT,
    escrow,
    amount: centsToUnits(amountCents),
    pixId: keccak256(toBytes(e2eId)),
    issuedAt: BigInt(now),
    expiresAt: BigInt(now + PROOF_TTL_SECONDS),
  };
}
