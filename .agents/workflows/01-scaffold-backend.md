# Workflow 01: Scaffold & Build Backend (Fastify + MySQL)

1. Inisialisasi proyek Node.js TypeScript dengan struktur folder:
   - `src/config/` (env, db pool, jwt)
   - `src/plugins/` (mysql, jwt, swagger, cors, helmet, rate-limit)
   - `src/modules/` (`auth`, `merchants`, `devices`, `settings`, `products`, `inventories`, `orders`, `sync`, `topup`, `reports`)
   - `src/utils/` (`merchantCodeGenerator.ts`, `documentNumberGenerator.ts`, `crypto.ts`)
2. Eksekusi migrasi skema MySQL dari `.agents/context/IMPLEMENTATION.md`.
3. Implementasikan utilitas `generateUniqueMerchantCode` dan generator penomoran dokumen sesuai `.agents/rules/database-and-naming.md`.
4. Bangun modul `auth` & `merchants` (registrasi merchant otomatis membuat outlet default `01` dan device default `D1`).
5. Bangun modul `sync` (`POST /api/v1/sync/orders`) dengan pemotongan token batch periodik dan row-level locking (`FOR UPDATE`).
6. Bangun modul `topup` beserta webhook *idempotent* untuk penambahan `token_balance`.
7. Verifikasi seluruh endpoint melalui Swagger UI di `/docs`.
