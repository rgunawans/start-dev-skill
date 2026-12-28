import Fastify from "fastify";
import pg from "pg";

const app = Fastify({ logger: true });
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });

app.post("/webhooks/payment", async (request, reply) => {
  const secret = process.env.WEBHOOK_SIGNING_SECRET;
  if (!secret) return reply.code(500).send({ error: "Missing webhook secret" });
  await pool.query("SELECT 1");
  return { received: true };
});

app.listen({ port: Number(process.env.PORT || 4000) });
