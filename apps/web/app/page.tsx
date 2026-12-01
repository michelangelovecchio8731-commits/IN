const cities = ['Milan', 'Rome', 'Venice', 'Paris', 'Saint-Tropez', 'London', 'Madrid', 'New York'];

// Placeholder until milestone 3 builds the real landing page and application form.
export default function Home() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-5xl flex-col px-6 py-10 sm:px-10">
      <header className="flex items-baseline justify-between">
        <span className="font-serif text-3xl tracking-wide">In</span>
        <span className="text-xs tracking-[0.25em] text-text-tertiary uppercase">
          By invitation
        </span>
      </header>

      <section className="flex flex-1 flex-col justify-center py-24">
        <h1 className="max-w-3xl font-serif text-5xl leading-[1.05] font-medium sm:text-7xl">
          The best of every city, quietly arranged.
        </h1>
        <p className="mt-8 max-w-xl text-lg leading-relaxed text-text-secondary">
          A private membership for people who travel often. Local insiders in eight cities, and a
          concierge who plans and books everything. You just arrive.
        </p>
        <p className="mt-12 text-sm tracking-[0.2em] text-accent uppercase">
          Applications open soon
        </p>
      </section>

      <footer className="border-t border-hairline pt-6">
        <ul className="flex flex-wrap gap-x-5 gap-y-2 text-sm text-text-tertiary">
          {cities.map((city) => (
            <li key={city}>{city}</li>
          ))}
        </ul>
      </footer>
    </main>
  );
}
