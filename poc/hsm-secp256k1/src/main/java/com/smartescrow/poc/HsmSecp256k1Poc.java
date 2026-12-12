package com.smartescrow.poc;

import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.KeyStore;
import java.security.PrivateKey;
import java.security.Provider;
import java.security.Security;
import java.security.Signature;
import java.security.cert.X509Certificate;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECGenParameterSpec;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import java.util.List;
import org.bouncycastle.asn1.ASN1Integer;
import org.bouncycastle.asn1.ASN1Sequence;
import org.bouncycastle.asn1.x500.X500Name;
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter;
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder;
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder;
import org.web3j.crypto.ECDSASignature;
import org.web3j.crypto.Keys;
import org.web3j.crypto.Sign;
import org.web3j.utils.Numeric;

/**
 * PoC P29: o SoftHSM2 gera e guarda chaves secp256k1, assina dentro do HSM e a aplicacao converte a assinatura para
 * o formato Ethereum (r, s, v) com low-s e recovery id, conferindo pelo endereco recuperado.
 *
 * <p>Uso: {@code provision} cria uma chave por papel (idempotente); {@code verify} roda as provas e imprime
 * PASS/FAIL; {@code sign <PAPEL> <mensagem>} imprime endereco e assinatura EIP-191 para conferencia externa.
 */
public final class HsmSecp256k1Poc {

  /** Papeis do signer-service (ADR 0003, D109, D110). */
  static final List<String> ROLES = List.of(
      "BRL_MINTER", "ATTESTOR", "SETTLER", "TERMS_APPROVER",
      "KYC_REGISTRAR", "AUDIT_ANCHOR", "RECOVERY_GUARDIAN", "PAYMASTER_SIGNER");

  /** Ordem da curva secp256k1 e metade dela (regra do low-s, EIP-2). */
  static final BigInteger N = Sign.CURVE_PARAMS.getN();
  static final BigInteger HALF_N = N.shiftRight(1);

  private final Provider p11;
  private final KeyStore keyStore;
  private int failures;
  private int highSCount;

  private HsmSecp256k1Poc(String configPath, char[] pin) throws Exception {
    Provider base = Security.getProvider("SunPKCS11");
    this.p11 = base.configure(configPath);
    Security.addProvider(p11);
    this.keyStore = KeyStore.getInstance("PKCS11", p11);
    keyStore.load(null, pin);
  }

  public static void main(String[] args) throws Exception {
    String config = System.getenv().getOrDefault("PKCS11_CONFIG", "/poc/pkcs11.cfg");
    String pin = System.getenv("HSM_USER_PIN");
    if (pin == null || pin.isBlank()) {
      throw new IllegalStateException("HSM_USER_PIN nao definido");
    }
    HsmSecp256k1Poc poc = new HsmSecp256k1Poc(config, pin.toCharArray());
    String mode = args.length == 0 ? "verify" : args[0];
    switch (mode) {
      case "provision" -> poc.provision();
      case "verify" -> System.exit(poc.verify() ? 0 : 1);
      case "sign" -> poc.printSignature(args[1], args[2]);
      default -> throw new IllegalArgumentException("modo desconhecido: " + mode);
    }
  }

  // ---------------------------------------------------------------- provisionamento

  /** Gera, dentro do HSM, uma chave secp256k1 por papel. A chave privada nunca existe fora do token. */
  void provision() throws Exception {
    for (String role : ROLES) {
      if (keyStore.containsAlias(role)) {
        System.out.println("existe  " + role + " " + address(role));
        continue;
      }
      KeyPairGenerator kpg = KeyPairGenerator.getInstance("EC", p11);
      kpg.initialize(new ECGenParameterSpec("secp256k1"));
      KeyPair kp = kpg.generateKeyPair();
      // O KeyStore PKCS#11 so expoe chave privada que tenha certificado; o certificado e assinado pelo proprio HSM.
      X509Certificate cert = selfSigned(role, kp);
      keyStore.setKeyEntry(role, kp.getPrivate(), null, new X509Certificate[] {cert});
      System.out.println("criado  " + role + " " + address(role));
    }
  }

  private X509Certificate selfSigned(String role, KeyPair kp) throws Exception {
    Instant now = Instant.now();
    X500Name subject = new X500Name("CN=" + role + ",O=Smart Escrow Lab");
    var builder = new JcaX509v3CertificateBuilder(subject, BigInteger.valueOf(now.toEpochMilli()), Date.from(now),
        Date.from(now.plus(3650, ChronoUnit.DAYS)), subject, kp.getPublic());
    var signer = new JcaContentSignerBuilder("SHA256withECDSA").setProvider(p11).build(kp.getPrivate());
    return new JcaX509CertificateConverter().getCertificate(builder.build(signer));
  }

  // ---------------------------------------------------------------- assinatura

  /** Assina o hash de 32 bytes no HSM e devolve a assinatura Ethereum (r, s, v) ja normalizada. */
  Sign.SignatureData signHash(String role, byte[] hash) throws Exception {
    PrivateKey key = (PrivateKey) keyStore.getKey(role, null);
    Signature ecdsa = Signature.getInstance("NONEwithECDSA", p11); // CKM_ECDSA sobre o hash, sem novo hash
    ecdsa.initSign(key);
    ecdsa.update(hash);
    byte[] der = ecdsa.sign();

    ASN1Sequence seq = ASN1Sequence.getInstance(der);
    BigInteger r = ASN1Integer.getInstance(seq.getObjectAt(0)).getPositiveValue();
    BigInteger s = ASN1Integer.getInstance(seq.getObjectAt(1)).getPositiveValue();
    if (s.compareTo(HALF_N) > 0) {
      s = N.subtract(s); // low-s: (r, n - s) tambem e valida, e so ela e aceita pelo ECDSA da OpenZeppelin
      highSCount++;
    }

    BigInteger expected = publicKey(role);
    ECDSASignature sig = new ECDSASignature(r, s);
    for (int recId = 0; recId < 2; recId++) {
      BigInteger recovered = Sign.recoverFromSignature(recId, sig, hash);
      if (expected.equals(recovered)) {
        return new Sign.SignatureData((byte) (27 + recId), Numeric.toBytesPadded(r, 32), Numeric.toBytesPadded(s, 32));
      }
    }
    throw new IllegalStateException("nenhum recovery id reproduz a chave publica de " + role);
  }

  BigInteger publicKey(String role) throws Exception {
    ECPublicKey pub = (ECPublicKey) keyStore.getCertificate(role).getPublicKey();
    byte[] x = Numeric.toBytesPadded(pub.getW().getAffineX(), 32);
    byte[] y = Numeric.toBytesPadded(pub.getW().getAffineY(), 32);
    byte[] xy = new byte[64];
    System.arraycopy(x, 0, xy, 0, 32);
    System.arraycopy(y, 0, xy, 32, 32);
    return new BigInteger(1, xy);
  }

  String address(String role) throws Exception {
    return Keys.toChecksumAddress(Keys.getAddress(publicKey(role)));
  }

  void printSignature(String role, String message) throws Exception {
    byte[] hash = Sign.getEthereumMessageHash(message.getBytes(StandardCharsets.UTF_8));
    Sign.SignatureData sd = signHash(role, hash);
    System.out.println("address   " + address(role));
    System.out.println("signature " + Numeric.toHexString(concat(sd)));
  }

  // ---------------------------------------------------------------- provas

  boolean verify() throws Exception {
    System.out.println("provider  " + p11.getName() + " / " + p11.getInfo());

    for (String role : ROLES) {
      check(keyStore.containsAlias(role), "chave " + role + " existe no HSM");
    }

    // 1. A chave privada nao sai do HSM.
    PrivateKey key = (PrivateKey) keyStore.getKey("BRL_MINTER", null);
    check(key.getEncoded() == null, "chave privada nao exportavel (getEncoded() == null)");

    // 2. Muitas assinaturas: low-s sempre, recovery sempre, endereco recuperado = endereco do papel.
    int total = 200;
    highSCount = 0;
    int ok = 0;
    long start = System.nanoTime();
    for (int i = 0; i < total; i++) {
      byte[] hash = Sign.getEthereumMessageHash(("prova " + i).getBytes(StandardCharsets.UTF_8));
      Sign.SignatureData sd = signHash("BRL_MINTER", hash);
      BigInteger s = new BigInteger(1, sd.getS());
      BigInteger recovered = Sign.signedMessageHashToKey(hash, sd);
      boolean lowS = s.compareTo(HALF_N) <= 0;
      if (lowS && recovered.equals(publicKey("BRL_MINTER"))) {
        ok++;
      }
    }
    double ms = (System.nanoTime() - start) / 1_000_000.0 / total;
    check(ok == total, ok + "/" + total + " assinaturas com low-s e endereco recuperado correto");
    System.out.printf("info      latencia media %.2f ms por assinatura (SoftHSM2, inclui recuperacao)%n", ms);
    System.out.println("info      " + highSCount + "/" + total + " assinaturas vieram do HSM com s alto e foram normalizadas");
    check(highSCount > 0, "o caminho de normalizacao do low-s foi exercitado");

    // 3. Papel errado: a assinatura de um papel nao se passa por outro.
    byte[] hash = Sign.getEthereumMessageHash("papel".getBytes(StandardCharsets.UTF_8));
    Sign.SignatureData attestor = signHash("ATTESTOR", hash);
    check(!Sign.signedMessageHashToKey(hash, attestor).equals(publicKey("BRL_MINTER")),
        "assinatura do ATTESTOR nao recupera o endereco do BRL_MINTER");

    System.out.println(failures == 0 ? "RESULTADO: PASS" : "RESULTADO: FAIL (" + failures + ")");
    return failures == 0;
  }

  private void check(boolean ok, String message) {
    System.out.println((ok ? "PASS      " : "FAIL      ") + message);
    if (!ok) {
      failures++;
    }
  }

  private static byte[] concat(Sign.SignatureData sd) {
    byte[] out = new byte[65];
    System.arraycopy(sd.getR(), 0, out, 0, 32);
    System.arraycopy(sd.getS(), 0, out, 32, 32);
    out[64] = sd.getV()[0];
    return out;
  }
}
