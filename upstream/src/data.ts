/**
 * The demo's fake data. Records carry more fields than any screen shows, as real APIs do, so the demo can show how
 * much `respond` leaves out.
 */

export type User = {
  readonly id: string;
  readonly name: string;
  readonly email: string;
  readonly avatarUrl: string;
  readonly bio: string;
  readonly createdAt: string;
  readonly locale: string;
  readonly timezone: string;
  readonly marketingOptIn: boolean;
  readonly internalNotes: string;
  readonly address: { readonly line1: string; readonly city: string; readonly postcode: string; readonly country: string };
};

export type Product = {
  readonly id: string;
  readonly name: string;
  readonly priceCents: number;
  readonly currency: string;
  readonly imageUrl: string;
  readonly description: string;
  readonly sku: string;
  readonly warehouse: string;
  readonly supplierId: string;
  readonly weightGrams: number;
  readonly tags: readonly string[];
};

const names = ['Ada Lovelace', 'Grace Hopper', 'Katherine Johnson', 'Margaret Hamilton', 'Radia Perlman'];
const products = ['Trail shoes', 'Rain jacket', 'Water bottle', 'Head torch', 'Day pack', 'Wool socks', 'Map case', 'Compass'];

/** A user for any id, the same each time: ids 1 to 5 have names, others get a generic one. */
export function user(id: string): User {
  const index = Number.parseInt(id, 10);
  const name = names[(index - 1) % names.length] ?? `User ${id}`;
  const slug = name.toLowerCase().replace(/[^a-z]+/g, '.');
  return {
    id,
    name,
    email: `${slug}@example.com`,
    avatarUrl: `https://picsum.photos/seed/user-${encodeURIComponent(id)}/200`,
    bio: `${name.split(' ')[0]} likes long walks and short build times.`,
    createdAt: '2024-03-14T09:26:53.000Z',
    locale: 'en-GB',
    timezone: 'Europe/London',
    marketingOptIn: false,
    internalNotes: 'Never shown to the app: respond leaves it out.',
    address: { line1: '1 Example Street', city: 'London', postcode: 'N1 9GU', country: 'GB' },
  };
}

/** A product for ids 1 to 8, or undefined. */
export function product(id: string): Product | undefined {
  const index = Number.parseInt(id, 10);
  const name = products[index - 1];
  if (name === undefined || String(index) !== id) return undefined;
  return {
    id,
    name,
    priceCents: 1500 + index * 750,
    currency: 'GBP',
    imageUrl: `https://picsum.photos/seed/product-${id}/400`,
    description: `${name}, chosen for the demo. A longer description that the list screen never needs.`,
    sku: `SP-${String(index).padStart(4, '0')}`,
    warehouse: 'LHR-2',
    supplierId: `sup_${index * 37}`,
    weightGrams: 200 + index * 90,
    tags: ['outdoor', index % 2 === 0 ? 'bestseller' : 'new'],
  };
}

export function allProducts(): readonly Product[] {
  return products.map((_, index) => product(String(index + 1))!);
}

/** A user's orders, the same each time for a given user. */
export function orders(userId: string): readonly { readonly id: string; readonly productId: string; readonly status: string; readonly placedAt: string; readonly totalCents: number; readonly paymentRef: string }[] {
  let seed = [...userId].reduce((sum, char) => sum + char.charCodeAt(0), 0);
  return [0, 1, 2].map((n) => {
    seed = (seed * 31 + 7) % 997;
    const productId = String((seed % 8) + 1);
    return {
      id: `ord_${seed}${n}`,
      productId,
      status: ['delivered', 'shipped', 'processing'][n]!,
      placedAt: new Date(Date.UTC(2026, 10, 20 - n * 6)).toISOString(),
      totalCents: product(productId)!.priceCents,
      paymentRef: `pay_${seed * 13}`,
    };
  });
}

export function reviews(productId: string): readonly { readonly author: string; readonly stars: number; readonly text: string }[] {
  const index = Number.parseInt(productId, 10) || 1;
  return [
    { author: names[index % names.length]!, stars: 5, text: 'Exactly as described.' },
    { author: names[(index + 2) % names.length]!, stars: 4, text: 'Good, but runs small.' },
  ];
}
