# Registration System

**Identity records / CPF check digits / email uniqueness / Java 21**

A local registration service with a responsive administrative interface and HTTP endpoints. It normalizes CPF and email, rejects invalid or duplicate records, and persists changes without an external database.

![Validation and persistence flow](docs/media/architecture.svg)

## Run

Windows: double-click `run.bat`. Linux/macOS: `sh run.sh`. Open **http://127.0.0.1:8782**. Java 21+ is required; `dist/app.jar` is included.

The interface supports creation, validation preview, search, editing and confirmed deletion. CPF is masked in the list. Editing asks for CPF again instead of returning it in the list response. A blank password during editing preserves the previous hash.

## Validation contract

| Rule | Implementation |
|---|---|
| CPF | Accepts 11 digits or standard punctuation; rejects repeated digits; computes both Mod 11 check digits |
| Email | ASCII mailbox/domain syntax; normalizes case; limits length; rejects empty labels and malformed domains |
| Uniqueness | Normalized CPF and email checked under the same synchronized mutation lock as persistence |
| Password | 12–256 characters; PBKDF2-HMAC-SHA256, 600,000 iterations, independent 128-bit salts, 256-bit derived keys |
| Output | No password hash or full CPF returned by the list endpoint |

The CPF checksum does **not** establish that a number exists or is active at Receita Federal. Email syntax and local uniqueness do **not** prove mailbox ownership or deliverability. The API explicitly returns verification flags as false. The example uses a reserved `.test` domain.

## API

Responses are JSON; request bodies use `application/x-www-form-urlencoded`.

| Method | Route | Fields |
|---|---|---|
| GET | `/api/registrations` | none |
| POST | `/api/validate` | `cpf`, `email`, optional existing `id` |
| POST | `/api/registrations` | `name`, `cpf`, `email`, `password` |
| PUT | `/api/registrations` | same fields plus `id`; blank password retains hash |
| DELETE | `/api/registrations` | `id` |

```sh
curl -X POST http://127.0.0.1:8782/api/validate \
  --data-urlencode 'cpf=111.111.111-11' \
  --data-urlencode 'email=demo@example.test'
```

An invalid or duplicate field is reported by validation; creation/update re-checks all rules. Mutations reject invalid input with 400, absent IDs with 404, duplicates with 409. The preview is advisory and not a reservation of a unique identifier.

## Storage and deployment boundary

`data/registrations.tsv` is ignored by Git. Rows use reversible Base64 encoding, **not encryption**; CPF, name and email remain personal data on disk. Passwords are salted hashes. Atomic replacement protects against partially written updates; the service is for a single local instance. It binds only to loopback, has a local-origin policy and does not implement login, access control or production identity verification. Use only synthetic data until authentication, encryption at rest, retention controls and a production database are added. Future mobile/web deployment requires HTTPS, authentication, authorization and verified email delivery.

## Verification

`sh test.sh` or `test.bat` recompiles and runs the 15 regression checks. Passed on Linux: CPF check digits, malformed addresses, case normalization, duplicate rejection, password hash/salt, masked output and persistence. HTTP integration additionally covered create/update/delete, validation preview and restart persistence. JavaScript syntax passed. Browser rendering was blocked by the environment; Windows runtime and CI results remain unverified.

## What the validator actually proves

The CPF check operates on exactly eleven ASCII digits after accepting either the plain or canonical formatted representation. For each check digit, multiply the preceding digits by descending weights, take the sum modulo 11 and map `11 - remainder` to zero when the result is 10 or 11. The second calculation includes the first check digit. Repeated-digit inputs are rejected even if they satisfy arithmetic. This is an integrity check, not identity verification.

Email normalization lowercases the entire string using `Locale.ROOT`; this deliberately treats case variants as duplicates in the local registry. It is a restricted ASCII address grammar, not full RFC 5322/SMTPUTF8 support. No DNS query, SMTP handshake, OTP or verification email is sent.

## The mutation boundary

```text
POST /api/validate  ──► field errors (advisory only)

POST /api/registrations
    parse bounded form
    enter synchronized API handler
    normalize + validate CPF / email
    check uniqueness against existing records (exclude own ID on update)
    derive salted password hash or retain existing hash
    write temporary store + force + atomic replace
    return masked record
```

The same mutation lock covers uniqueness and persistence. Two concurrent requests cannot both commit the same normalized CPF within a single server instance. The implementation scans the bounded collection rather than maintaining a separate persistent index. The preview can become stale and never reserves an identifier.

### Stored password format

```
pbkdf2-sha256$600000$<base64 salt>$<base64 derived key>
```

The salt comes from `SecureRandom`; the derived key is 256 bits. The hash is never returned in the HTTP representation. The system does not implement credential authentication, account recovery, rate-limited login, sessions, MFA or email confirmation. A blank password during an edit retains the stored hash; a new record requires 12–256 characters.

## Failure cases for an integrating client

| Case | Outcome |
|---|---|
| Repeated CPF / email | `409`, normalized comparison |
| Invalid check digits or email syntax | `400` on mutation; field errors in preview |
| Missing registration | `404` |
| Duplicate form field or malformed encoding | `400` |
| Body greater than 64 KiB | `413` |
| Wrong request content type | `415` |
| Unapproved host/origin | `403` |
| I/O failure | `500`, prior in-memory state retained |

Keep `data/` out of version control. The stored names, emails and CPF are not encrypted, and masking protects presentation only. This local single-process service must not be exposed publicly as a real identity registry. A production integration needs access control, verified email ownership, retention and deletion policies, transport security, and appropriate database constraints.

The animated architecture graphic documents the validation path; it is not a screenshot. The real browser UI is bundled in the executable and can be inspected locally without external resources.
