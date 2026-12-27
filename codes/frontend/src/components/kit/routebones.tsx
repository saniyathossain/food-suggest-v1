// The shape of a page until its code and first data are here, on the first visit and on the way to another page: the page's own panes in their
// own places (the member's Today, a page about one thing, a list), painted by one layer (kit/ink.tsx). In the first bundle, so kept short.
import { isCooking } from '@/lib/section';
import { Bone, Bones, HillBone, Say } from '@/components/kit/ink';
import { wasSignedIn } from '@/lib/auth';
import { checklistHidden, planSeen } from '@/lib/firstrun';
import { translate, type MessageKey } from '@/lib/i18n';
import { cn } from '@/lib/utils';

type Tile = readonly [name: string, fruit: string];
const MEMBER_TILES: readonly Tile[] = [['meal', 'mango'], ['season', 'papaya'], ['water', 'water'], ['day', 'almond']];
const VISITOR_TILES: readonly Tile[] = [['meal', 'mango'], ['season', 'papaya'], ['recipes', 'lime'], ['water', 'water'], ['conditions', 'melon'], ['day', 'almond']];

/** The tiles of pages/home/tiles.tsx, in the colours of their fruit at once. */
const TileShapes = ({ tiles, member }: { tiles: readonly Tile[]; member?: boolean }) => (
  <div className="fruit-grid" data-for={member ? 'member' : undefined}>
    {tiles.map(([name, fruit]) => (
      <div key={name} className="fruit-tile juice" data-tile={name} data-fruit={fruit}>
        <div className="fruit-glass"><h2><Say size={10} /></h2><p><Say size={24} /></p></div>
      </div>
    ))}
  </div>
);

/** A pane of the member's page: its name, and a chart or rows. */
export function PaneShape({ className, rows, chart = 'min-h-40' }: Readonly<{ className: string; rows?: number; chart?: string }>) {
  return (
    <div className={cn('dash-pane surface rounded-xl', className)}>
      <header><Say as="h2" size={16} /><Say as="p" size={34} /></header>
      {rows ? Array.from({ length: rows }, (_, row) => <div key={row} className="flex justify-between gap-6 py-2"><Say size={9 + ((row * 5) % 8)} /><Say size={6} /></div>) : <HillBone className={cn('flex-1', chart)} />}
    </div>
  );
}

/** pages/home/Dashboard.tsx, under its greeting and tiles. */
export function GraphsShape() {
  return (
    <div className="dash">
      <PaneShape className="md:col-span-2 xl:col-span-8" chart="min-h-72" />
      <PaneShape className="xl:col-span-4" rows={6} />
      <PaneShape className="xl:col-span-4" />
      <PaneShape className="xl:col-span-4" />
      <PaneShape className="xl:col-span-4" rows={4} />
    </div>
  );
}

/** The guided first run (journey/FirstRun.tsx), as tall as it stands. */
export const FirstRunShape = () => (
  <div className="surface flex h-[421px] flex-col gap-4 overflow-hidden rounded-xl p-5 sm:h-[194px] xl:h-[90px] xl:flex-row xl:items-center">
    <Say size={20} className="text-title-3" />
    <div className="grid w-full flex-1 gap-2 max-xl:flex-none sm:grid-cols-4">{[0, 1, 2, 3].map((step) => <Bone key={step} className="h-11 rounded-full" />)}</div>
    <Bone className="h-12 w-40 shrink-0 rounded-full" />
  </div>
);

/** The member's Today. */
export function MemberBones() {
  return (
    <Bones name="page" className="home grid gap-5">
      <div className="flex flex-wrap items-baseline gap-x-4 gap-y-0.5"><Say as="h1" size={14} className="text-large-title" /><Say as="p" size={30} className="text-callout" /></div>
      {!planSeen() && !checklistHidden() && <FirstRunShape />}
      <TileShapes member tiles={MEMBER_TILES} />
      <GraphsShape />
    </Bones>
  );
}

/** The visitor's front page: its headline and the capsule of glass are known, today's food is not. */
const VisitorBones = () => (
  <Bones name="page" className="home grid gap-6 lg:gap-8">
    <div className="front">
      <h1 className="front-title">{translate('front.title')}</h1>
      <span className="front-food block aspect-[5/3]" />
      <div className="front-find glass"><Say as="p" size={24} className="flex-1 truncate px-4 text-start" /><Bone className="h-12 w-32 rounded-full" /></div>
    </div>
    <TileShapes tiles={VISITOR_TILES} />
  </Bones>
);

/** A page about one thing: the way back, its band, the words under it. */
const ThingBones = () => (
  <Bones name="page" className="grid gap-10">
    <Say size={26} className="text-footnote" />
    <div className="band juice" data-fruit="almond" data-picture="cutout">
      <div className="band-plate"><Say size={12} /><Say as="h1" size={16} className="text-large-title" /><Say as="p" size={90} /></div>
    </div>
    <div className="grid gap-4 md:grid-cols-3">{[0, 1, 2].map((index) => <div key={index} className="surface grid min-h-48 content-start gap-3 rounded-xl p-5"><Say size={14} className="text-headline" /><Say size={70} className="text-subhead" /></div>)}</div>
  </Bones>
);

/** The list pages open with a pane of their own (kit/stage.tsx): its words are known before the list is. */
const STAGES: Readonly<Record<string, readonly [MessageKey, MessageKey]>> = {
  '/foods': ['stage.foods', 'stage.foodsSoft'],
  '/recipes': ['stage.recipes', 'stage.recipesSoft'],
  '/read': ['stage.read', 'stage.readSoft'],
};

function ListHead({ path }: { path: string }) {
  const [title, soft] = STAGES[path] ?? [];
  if (!title || !soft) return <HeadShape />;
  return (
    <div className="surface stage">
      <h1>{translate(title)} <span className="soft">{translate(soft)}</span></h1>
      <Say as="p" size={50} className="stage-lead" />
      <div className="stage-count">
        <p className="stage-figure"><Say size={2} /><small><Say size={9} /></small></p>
        <Say as="p" size={32} className="text-subhead" />
        <Bone className="mt-2.5 h-1.5 w-full rounded-full" />
      </div>
      <p className="stage-rows"><Say size={24} /></p>
      <div className="stage-plate" />
    </div>
  );
}

/** Every other page: its head, the bar of filters, cards. */
const ListBones = ({ path }: { path: string }) => (
  <Bones name="page" className="grid gap-6">
    <ListHead path={path} />
    <div className="filter-bar flex flex-wrap gap-2"><Bone className="h-11 w-full rounded-full sm:w-96" /><Bone className="h-11 w-28 rounded-full" /><Bone className="h-11 w-28 rounded-full" /></div>
    <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
      {[0, 1, 2, 3, 4, 5, 6, 7].map((index) => (
        <div key={index} className="surface grid content-start gap-3 rounded-xl p-2.5"><Bone className={path === '/medicines' ? 'm-2 size-12 rounded-xl' : 'aspect-video w-full rounded-lg'} /><Say size={14} className="mx-2 text-headline" /><Say size={48} className="mx-2 mb-2 text-subhead" /></div>
      ))}
    </div>
  </Bones>
);

/** pages/Medicines.tsx for a member: the parts, the day, the list and the form. */
const MedicinesBones = () => (
  <Bones name="page" className="grid gap-6">
    <HeadShape />
    <Bone className="h-11 w-80 max-w-full rounded-full" />
    <PaneShape className="min-h-64" rows={4} />
    <PaneShape className="" rows={3} />
  </Bones>
);

/** kit/pagehead.tsx. */
const HeadShape = () => (
  <div className="page-head">
    <Bone className="page-sign rounded-2xl" />
    <div className="page-head-words"><Say as="h1" size={16} /><Say as="p" size={52} /></div>
  </div>
);

/** The opening pane of the plan (its greeting beside the day), the facts about the person, the first part. */
export const PlanShape = () => (
  <Bones name="plan" className="grid gap-5">
    <div className="surface grid gap-6 rounded-xl p-6 lg:grid-cols-2">
      <div className="grid content-start gap-4"><Say size={14} className="text-footnote" /><Say as="h2" size={13} className="text-large-title" /><Say as="p" size={110} /><Bone className="h-14 w-full max-w-sm rounded-full" /></div>
      <div className="grid grid-cols-3 gap-3"><Bone className="col-span-3 h-28 rounded-xl" />{[0, 1, 2].map((pane) => <Bone key={pane} className="h-32 rounded-xl" />)}</div>
    </div>
    <div className="flex flex-wrap gap-2">{[0, 1, 2, 3].map((chip) => <Bone key={chip} className="h-9 w-24 rounded-full" />)}</div>
    <PaneShape className="" rows={5} />
  </Bones>
);

/** The person's own pages, tools and prices: their head and their panes. */
function OwnBones({ path }: { path: string }) {
  if (path === '/plan') return <><Bones name="page" className="mb-5 flex justify-end gap-2"><Bone className="h-11 w-36 rounded-full" /><Bone className="h-11 w-28 rounded-full" /></Bones><PlanShape /></>;
  const isPair = path === '/fasting' || path === '/tools/bmi';
  if (path === '/pricing') return <Bones name="page" className="grid gap-8"><div className="grid justify-items-center gap-3 text-center"><Say as="h1" size={8} className="text-display" /><Say as="p" size={60} /></div><div className="grid gap-4 md:grid-cols-3">{[0, 1, 2].map((tier) => <PaneShape key={tier} className="" rows={10} />)}</div></Bones>;
  return (
    <Bones name="page" className="grid gap-6">
      <HeadShape />
      <div className={cn('grid gap-5', isPair && 'lg:grid-cols-2')}><PaneShape className="min-h-72" rows={isPair ? 8 : 5} />{(isPair || path === '/planner') && <PaneShape className="" rows={isPair ? 8 : 4} />}</div>
    </Bones>
  );
}

/** Signing in: a small card in the middle, as pages/Auth.tsx sets it. */
const FormBones = () => (
  <Bones name="page" className="grid min-h-[72dvh] place-items-center">
    <div className="surface grid w-full max-w-md gap-5 rounded-xl p-6 sm:p-8">
      <Bone className="size-14 rounded-2xl" />
      <div><Say as="h1" size={9} className="text-title-1" /><Say as="p" size={52} className="mt-1 text-subhead" /></div>
      {[0, 1].map((field) => <div key={field} className="grid gap-1.5"><Say size={8} className="text-subhead" /><Bone className="h-12 w-full rounded-full" /></div>)}
      <Bone className="h-12 w-full rounded-full" /><Say size={16} className="text-subhead" /><Say size={22} className="text-subhead" />
    </div>
  </Bones>
);

/** Make a recipe: its pot beside the sum. */
const MakerBones = () => (
  <Bones name="page" className="grid gap-6">
    <HeadShape />
    <div className="maker"><PaneShape className="min-h-96" rows={5} /><div className="surface flex items-center gap-6 rounded-xl p-5"><Bone className="size-34 shrink-0 rounded-full" /><Say size={40} /></div></div>
  </Bones>
);

/** Cook mode: the step in large type beside what goes in. */
const CookBones = () => (
  <Bones name="page" className="cook">
    <div className="cook-top"><Bone className="size-11 rounded-full" /><Say as="p" size={20} className="text-headline" /></div>
    <Bone className="cook-way h-1.5 rounded-full" />
    <div className="surface cook-stage"><Say size={11} className="text-subhead" /><Say as="p" size={120} className="cook-words" /></div>
    <div className="cook-side"><PaneShape className="" rows={6} /></div>
  </Bones>
);

/** An idea for a dish: the question over the dish and its sum. */
const IdeaBones = () => (
  <Bones name="page" className="grid gap-6">
    <HeadShape />
    <PaneShape className="min-h-60" rows={3} />
  </Bones>
);

function shapeOf(path: string) {
  if (isCooking(path)) return <CookBones />;
  if (path === '/recipes/idea') return <IdeaBones />;
  if (path === '/recipes/make') return <MakerBones />;
  if (path === '/medicines' && wasSignedIn()) return <MedicinesBones />;
  if (/^\/(condition|food|recipe|read|medicines)\/[^/]+$/.test(path)) return <ThingBones />;
  if (/^\/(login|register|forgot|reset)$/.test(path)) return <FormBones />;
  if (/^\/(plan|planner|fasting|pricing|account|welcome|admin|tools)(\/|$)/.test(path)) return <OwnBones path={path} />;
  return <ListBones path={path} />;
}

export function RouteBones({ path }: { path: string }) {
  if (path === '/') return <main><div className="page pt-6">{wasSignedIn() ? <MemberBones /> : <VisitorBones />}</div></main>;
  return <main className="page">{shapeOf(path)}</main>;
}
