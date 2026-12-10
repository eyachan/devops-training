// Phase 10: short smoke test - 5 virtual users for 1 minute
//   docker run --rm -i --network host -e BASE_URL=http://localhost:8080 grafana/k6 run - < loadtest/smoke.js
import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  vus: 5,
  duration: '1m',
  // The test fails (exit code 99) if these SLO-style thresholds are missed
  thresholds: {
    http_req_failed: ['rate<0.005'],     // fewer than 0.5 % errors
    http_req_duration: ['p(95)<500'],    // p95 under 500 ms
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';
const JSON_HEADERS = { headers: { 'Content-Type': 'application/json' } };

export default function () {
  const created = http.post(
    `${BASE_URL}/api/tasks`,
    JSON.stringify({ title: `k6 task ${__VU}-${__ITER}` }),
    JSON_HEADERS,
  );
  check(created, { 'create returns 201': (r) => r.status === 201 });

  const list = http.get(`${BASE_URL}/api/tasks`);
  check(list, { 'list returns 200': (r) => r.status === 200 });

  if (created.status === 201) {
    const id = created.json('id');
    const one = http.get(`${BASE_URL}/api/tasks/${id}`);
    check(one, { 'get returns 200': (r) => r.status === 200 });
  }

  sleep(1);
}
