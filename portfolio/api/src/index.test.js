const request = require('supertest');
const app = require('./index');

test('POST /api/contact valide → 200', async () => {
  const res = await request(app).post('/api/contact')
    .send({ name: 'Alice', email: 'a@b.com', message: 'Hello' });
  expect(res.statusCode).toBe(200);
});

test('POST /api/contact invalide → 400', async () => {
  const res = await request(app).post('/api/contact')
    .send({ name: 'A', email: 'bad', message: '' });
  expect(res.statusCode).toBe(400);
});

test('injection SQL traitée comme texte', async () => {
  const res = await request(app).post('/api/contact')
    .send({ name: "'; DROP TABLE contacts;--", email: 'a@b.com', message: 'x' });
  expect([200, 400]).toContain(res.statusCode);
});

const { SQSClient, GetQueueUrlCommand, ReceiveMessageCommand } = require('@aws-sdk/client-sqs');

const sqsTest = process.env.SQS_QUEUE_NAME ? test : test.skip;

sqsTest('intégration : le contact est notifié dans SQS (Floci)', async () => {
  const unique = `Test SQS ${Date.now()}`;
  const res = await request(app).post('/api/contact')
    .send({ name: 'Alice', email: 'a@b.com', message: unique });
  expect(res.statusCode).toBe(200);

  const sqs = new SQSClient({ endpoint: process.env.AWS_ENDPOINT_URL, useQueueUrlAsEndpoint: false });
  const { QueueUrl } = await sqs.send(new GetQueueUrlCommand({ QueueName: process.env.SQS_QUEUE_NAME }));
  const out = await sqs.send(new ReceiveMessageCommand({
    QueueUrl, MaxNumberOfMessages: 10, WaitTimeSeconds: 5,
  }));
  const bodies = (out.Messages || []).map((m) => m.Body);
  expect(bodies.some((b) => b.includes(unique))).toBe(true);
});
