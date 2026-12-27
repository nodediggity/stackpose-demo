import { reset } from './reset.ts';

function required(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`${name} isn't set`);
  return value;
}

const report = await reset(
  {
    domain: required('AUTH0_DOMAIN'),
    clientId: required('AUTH0_CLIENT_ID'),
    clientSecret: required('AUTH0_CLIENT_SECRET'),
    demoEmail: required('DEMO_EMAIL'),
    demoPassword: required('DEMO_PASSWORD'),
  },
  fetch,
);
console.log(`demo user ${report.demoUser}; ${report.deleted} other user(s) deleted`);
