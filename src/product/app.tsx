import type { Address } from "viem";
import { BookOpen } from "lucide-react";
import { useState } from "react";
import { flushSync } from "react-dom";
import { JollofStoryf142Abi, JollofStoryf142Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { G, P, T, gd, many, same, who, type Ctx, type Product, type View } from "../studio/kit";

const address = JollofStoryf142Address[chain.id];
const load = (user: Address) => publicClient.readContract({ address: address!, abi: JollofStoryf142Abi, functionName: "look", args: [user], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const page = (id: number, from: number, writer: number, choice: string, text: string, kids: number, loved: number) => ({ id: BigInt(id), from: BigInt(from), writer: P(writer), choice, text, kids: BigInt(kids), loved: G(loved) });
const sample: Data = { time: T, title: "The Last Bus", count: 5n, loved: G(340), mine: 1n, pages: [page(0, 0, 2, "The Last Bus", "The last bus to campus never stops at the old gate. Tonight it did, and the driver called me by my mother’s name.", 2, 120), page(1, 0, 3, "Get on the bus", "Every seat was taken, but nobody had a face.", 1, 80), page(2, 0, 1, "Run home", "I ran until I heard the engine beside me, keeping pace.", 0, 60), page(3, 1, 4, "Sit down anyway", "The person next to me passed me a ticket. It had tomorrow’s date.", 0, 50), page(4, 1, 5, "Ask who they are", "They all answered at once, in my own voice.", 0, 30)] };

function Book({ d, me, go }: { d: Data; me: Address; go: Ctx<Data>["go"] }) {
  const [at, setAt] = useState(0), p = d.pages[at], next = d.pages.filter((x) => x.id !== 0n && Number(x.from) === at);
  const turn = (to: number) => { if ("startViewTransition" in document) document.startViewTransition(() => flushSync(() => setAt(to))); else setAt(to); };
  if (!p) return <div className="book"><p>Once upon a time…</p><small>The first page is still blank.</small></div>;
  return <div className="book"><small>{at ? "“" + p.choice + "”" : d.title} · by {who(p.writer, me)}</small><p>{p.text}</p><div className="paths">
    {next.map((x) => <button key={String(x.id)} type="button" className="second" onClick={() => turn(Number(x.id))}>{x.choice}</button>)}
    {p.kids < 3n && !same(p.writer, me) && <button type="button" className="chip" onClick={() => go({ label: "Write what happens next", done: "Your page is in the book", method: "writePage", fields: [{ key: "choice", label: "The choice that leads here", kind: "text", hint: "Get on the bus" }, { key: "text", label: "Your page", kind: "long" }], args: (f) => [p.id, f.text("choice"), f.long("text")] })}>Write what happens next</button>}
    <div className="acts row">{at > 0 && <button type="button" className="chip" onClick={() => turn(Number(p.from))}>Back a page</button>}{!same(p.writer, me) && <button type="button" className="chip" onClick={() => go({ label: "Thank the writer", done: "The writer got it", method: "thank", fields: [{ key: "amount", label: "Amount (G$)", kind: "gd", hint: "10" }], args: (f) => [p.id, f.gd("amount")], spend: (f) => f.gd("amount") })}>Thank the writer</button>}</div></div></div>;
}

function view({ d, me, boss, go }: Ctx<Data>): View {
  const best = [...d.pages].sort((a, b) => Number(b.loved - a.loved));
  return {
    scene: <Book d={d} me={me} go={go} />,
    stats: [["Pages", String(d.count)], ["Sent to writers", gd(d.loved)], ["You wrote", many(d.mine, "page")]],
    title: !d.pages.length ? (boss ? "Write the first page" : "The book is still blank") : "Read, then add a page", text: !d.pages.length ? "Give it a title and an opening nobody can ignore." : "Follow a path in the book. Where one is open, the next page is yours.",
    acts: [!d.pages.length && boss && { label: "Write the first page", done: "Your story has begun", method: "openBook", fields: [{ key: "title", label: "Title", kind: "text", hint: "The Last Bus" }, { key: "text", label: "How it opens", kind: "long", hint: "The last bus never stops here. Tonight it did." }], args: (f) => [f.text("title"), f.long("text")] }],
    list: { title: "Most loved pages", empty: "Pages people thank will show here.", cards: best.slice(0, 6).map((p) => ({ id: String(p.id), title: p.choice, note: "by " + who(p.writer, me), value: gd(p.loved), bar: Number(p.loved) / Math.max(1, Number(best[0].loved)) })) },
  };
}

export const product: Product<Data> = { address, abi: JollofStoryf142Abi, icon: BookOpen, load, sample, view,
  layout: [["cover",["words"]],["page",["picture","scene"]],["shelf",["next","extra","stats","list","how"]]],
  how: [
  "The first page sets the scene.",
  "Every page can lead to three more. Pick a path to read on.",
  "Where a path is open, write the next page. You can’t follow your own page, so the story always changes hands.",
  "Loved a page? Send G$ straight to its writer."
] };
