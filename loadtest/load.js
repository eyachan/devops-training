// Phase 10: ramp-up load test (about 6 minutes) - watch Grafana while it runs
//   docker run --rm -i --network host -e BASE_URL=http://localhost:8080 grafana/k6 run - < loadtest/load.js
import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  stages: [
    { duration: '1m', target: 10 },   // warm up
    { duration: '3m', target: 30 },   // steady load
    { duration: '1m', target: 60 },   // spike
    { duration: '1m', target: 0 },    // ramp down
  ],
  thresholds: {
    http_req_failed: ['rate<0.005'],
    http_req_duration: ['p(95)<500', 'p(99)<1500'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:8080';

export default function () {
  // 80 % reads, 20 % writes: a common shape for a CRUD API
  if (Math.random() < 0.8) {
    const res = http.get(`${BASE_URL}/api/tasks`);
    check(res, { 'list 200': (r) => r.status === 200 });
  } else {
    const res = http.post(
      `${BASE_URL}/api/tasks`,
      JSON.stringify({ title: `load ${__VU}-${__ITER}` }),
      { headers: { 'Content-Type': 'application/json' } },
    );
    check(res, { 'create 201': (r) => r.status === 201 });
  }
  sleep(0.5);
}
