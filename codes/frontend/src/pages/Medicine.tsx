// One medicine: its name and group, how the label says to take it (before, with or after food), the foods and drinks that matter with it,
// the medicines it conflicts with, the brands sold here, other medicines of its group, and the way to add it to a profile. Every note names its
// source. The message is always: ask your doctor or pharmacist, and never stop a medicine on your own.
import { Heading } from '@/components/kit/heading';
import { Foods } from '@/components/icons';
import { ListRows, Pill, Plus } from '@/components/icons/page';
import { Crumbs } from '@/components/journey/Crumbs';
import { ErrorBox } from '@/components/kit/loaderror';
import { RouteBones } from '@/components/kit/routebones';
import { Cite, DrugNotes, FoodNotes } from '@/components/medicine/Findings';
import { MedicineCardView, MedicineSign } from '@/components/medicine/MedicineCard';
import { PlateSign } from '@/components/medicine/PlateSign';
import { buttonClass } from '@/components/ui/button-styles';
import { Disclaimer } from '@/components/Sources';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { whyMissing } from '@/lib/refusal';
import { onLink } from '@/lib/router';
import NotFound from '@/pages/NotFound';
import type { MedicineDetail } from '@/lib/types';

export default function Medicine({ slug }: { slug: string }) {
  const { translate, lang } = useI18n();
  const { data, error } = useResource<MedicineDetail>(endpoints.medicine(slug, lang));
  if (error?.status === 404) return <NotFound />;
  if (error) return <main className="page"><ErrorBox message={whyMissing(error, translate)} /></main>;
  if (!data) return <RouteBones path="/medicines/one" />;
  const { generic } = data;
  return (
    <main className="page grid gap-8">
      <Crumbs trail={[{ href: '/medicines', label: translate('library.title') }]} here={generic.name} />
      <header className="surface med-head">
        <MedicineSign group={generic.group} image={data.image} large />
        <div className="grid gap-1">
          <h1 className="text-large-title">{generic.name}</h1>
          <p className="text-callout text-muted-foreground">{generic.group}</p>
        </div>
        <div className="flex flex-wrap gap-2 md:justify-end">
          <a href={`/medicines?part=mine&medicine=${encodeURIComponent(generic.slug)}`} onClick={onLink} className={buttonClass('default', 'lg')}><Plus /> {translate('library.addToProfile')}</a>
          <a href={`/medicines?part=check&with=${encodeURIComponent(generic.slug)}`} onClick={onLink} className={buttonClass('outline', 'lg')}>{translate('library.checkThis')}</a>
        </div>
        <div className="med-how">
          <PlateSign timing={generic.food_timing} />
          <div className="grid gap-1">
            <h2 className="text-title-3">{translate(`meds.foodOptions.${generic.food_timing}`)}</h2>
            <p className="max-w-[62ch] text-callout">{generic.how_to_take || translate('library.noLabel')}</p>
            <Cite source={generic.source} />
          </div>
        </div>
      </header>
      <div className="grid items-start gap-8 lg:grid-cols-2">
        <section aria-labelledby="food-notes" className="grid gap-3">
          <Heading icon={Foods} as="h2" id="food-notes" className="text-title-3">{translate('library.foodTitle')}</Heading>
          {data.foods.length === 0 ? <p className="text-subhead text-muted-foreground">{translate('library.noFood')}</p> : <FoodNotes rows={data.foods} named={false} />}
        </section>
        <section aria-labelledby="drug-notes" className="grid gap-3">
          <Heading icon={Pill} as="h2" id="drug-notes" className="text-title-3">{translate('library.drugTitle')}</Heading>
          {data.drugs.length === 0 ? <p className="text-subhead text-muted-foreground">{translate('library.noDrugs')}</p> : <DrugNotes rows={data.drugs} />}
        </section>
      </div>
      {data.brands.length > 0 && (
        <section aria-labelledby="brands" className="grid gap-3">
          <Heading icon={ListRows} as="h2" id="brands" className="text-title-3">{translate('library.brands')}</Heading>
          <ul className="grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
            {data.brands.map((brand) => (
              <li key={brand.id} className="grid gap-0.5 rounded-xl border bg-card px-4 py-3">
                <strong className="text-subhead">{brand.brand} {brand.strength && <span className="font-normal text-muted-foreground">· {brand.strength}</span>}</strong>
                <span className="text-footnote text-muted-foreground">{brand.company} · {brand.form}</span>
              </li>
            ))}
          </ul>
        </section>
      )}
      {data.related.length > 0 && (
        <section aria-labelledby="related" className="grid gap-3">
          <Heading icon={Pill} as="h2" id="related" className="text-title-3">{translate('library.related')}</Heading>
          <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {data.related.map((item) => (
              <MedicineCardView key={item.slug} item={item} />
            ))}
          </div>
        </section>
      )}
      <Disclaimer />
    </main>
  );
}
