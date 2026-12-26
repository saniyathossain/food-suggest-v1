// The Filters menu of a list (Prep's): the kinds of filter on the left, the values of the open one on the right with a tick and a live
// count each, and one search box over all of them. Choosing keeps the menu open, so several can be picked in one go. Keys: arrows up
// and down move, Enter picks, left and right change the kind while the box is empty, Esc closes.
import { Fragment, useEffect, useId, useRef, useState, type KeyboardEvent, type ReactNode } from 'react';
import { ChevronDown, Search, type AppIcon } from '@/components/icons';
import { Check, Filter } from '@/components/icons/page';
import { Rolling } from '@/components/kit/rolling';
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/popover';
import { useI18n } from '@/lib/i18n';

export interface FilterOption {
  value: string;
  label: string;
  /** what choosing it would show now, every other filter kept */
  count?: number | undefined;
  icon?: ReactNode;
}
export interface FilterField {
  key: string;
  label: string;
  icon: AppIcon;
  options: FilterOption[];
  picked: string[];
  /** one value at a time (a round tick); choosing it again takes it away */
  single?: boolean | undefined;
  onSet: (values: string[]) => void;
}
type Hit = { field: FilterField; option: FilterOption };

const hitsOf = (field: FilterField): Hit[] => field.options.map((option) => ({ field, option }));
const hasWords = ({ field, option }: Hit, words: string[]): boolean => {
  const text = `${field.label} ${option.label}`.toLowerCase();
  return words.every((word) => text.includes(word));
};

function pick({ field, option }: Hit) {
  const isOn = field.picked.includes(option.value);
  if (field.single) return field.onSet(isOn ? [] : [option.value]);
  return field.onSet(isOn ? field.picked.filter((value) => value !== option.value) : [...field.picked, option.value]);
}

function Value({ id, hit, isActive, onReach }: { id: string; hit: Hit; isActive: boolean; onReach: () => void }) {
  const { num } = useI18n();
  const { field, option } = hit;
  const isOn = field.picked.includes(option.value);
  const isEmpty = option.count === 0 && !isOn;
  return (
    <li id={id} role="option" aria-selected={isOn} data-state={isOn ? 'in' : 'none'} data-active={isActive ? '' : undefined} data-none={isEmpty ? '' : undefined} onPointerMove={isActive ? undefined : onReach} onPointerDown={(event) => event.preventDefault()} onClick={() => pick(hit)}>
      <i className="tick-box" data-round={field.single ? '' : undefined} aria-hidden>
        {isOn && <Check size={13} strokeWidth={2.6} className="check-pop" />}
      </i>
      {option.icon}
      <span className="option-name">{option.label}</span>
      {option.count !== undefined && <small>{num(option.count)}</small>}
    </li>
  );
}

function Panes({ fields, open, onOpen, count }: { fields: FilterField[]; open: FilterField; onOpen: (key: string) => void; count: string }) {
  const { translate, num } = useI18n();
  const id = useId();
  const [typed, setTyped] = useState('');
  const [active, setActive] = useState(0);
  const list = useRef<HTMLUListElement>(null);
  const words = typed.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const isTyped = words.length > 0;
  const hits = isTyped ? fields.flatMap(hitsOf).filter((hit) => hasWords(hit, words)) : hitsOf(open);
  useEffect(() => {
    list.current?.querySelector('[data-active]')?.scrollIntoView({ block: 'nearest' });
  }, [active]);
  const show = (key: string) => {
    onOpen(key);
    setTyped('');
    setActive(0);
  };
  const turn = (by: number) => show(fields[(fields.indexOf(open) + by + fields.length) % fields.length]?.key ?? open.key);
  const onKeyDown = (event: KeyboardEvent) => {
    if (event.nativeEvent.isComposing || event.altKey || event.ctrlKey || event.metaKey) return;
    const reached = hits[active];
    if (event.key === 'ArrowDown') setActive((active + 1) % Math.max(1, hits.length));
    else if (event.key === 'ArrowUp') setActive((active - 1 + hits.length) % Math.max(1, hits.length));
    else if (event.key === 'ArrowRight' && !typed) turn(1);
    else if (event.key === 'ArrowLeft' && !typed) turn(-1);
    else if (event.key === 'Enter' && reached) pick(reached);
    else return;
    event.preventDefault();
  };
  return (
    <>
      <label className="menu-find">
        <Search size={16} />
        <input
          type="search"
          role="combobox"
          aria-expanded="true"
          aria-controls={id}
          aria-activedescendant={hits[active] ? `${id}-${active}` : undefined}
          aria-label={translate('list.findFilter')}
          placeholder={translate('list.findFilter')}
          maxLength={60}
          value={typed}
          onKeyDown={onKeyDown}
          onChange={(event) => {
            setTyped(event.target.value);
            setActive(0);
          }}
        />
      </label>
      <div className="filter-panes">
        <div className="filter-fields" role="group" aria-label={translate('foods.filters')}>
          {fields.map((field) => {
            const found = hits.filter((hit) => hit.field === field).length;
            return (
              <button key={field.key} type="button" aria-pressed={!isTyped && field === open} data-off={isTyped && found === 0 ? '' : undefined} onClick={() => show(field.key)}>
                <field.icon size={17} />
                <span>{field.label}</span>
                {field.picked.length > 0 && <b className="sum">{num(field.picked.length)}</b>}
              </button>
            );
          })}
        </div>
        <ul ref={list} role="listbox" id={id} aria-label={isTyped ? translate('foods.filters') : open.label} aria-multiselectable className="filter-values">
          {hits.map((hit, index) => (
            <Fragment key={`${hit.field.key}/${hit.option.value}`}>
              {isTyped && hits[index - 1]?.field !== hit.field && (
                <li className="menu-group" role="presentation">
                  {hit.field.label}
                </li>
              )}
              <Value id={`${id}-${index}`} hit={hit} isActive={index === active} onReach={() => setActive(index)} />
            </Fragment>
          ))}
          {hits.length === 0 && (
            <li className="filter-nothing" role="presentation">
              {translate('table.noRows')}
            </li>
          )}
        </ul>
      </div>
      <p role="status" className="filter-left">
        <Rolling text={count} />
      </p>
    </>
  );
}

export function FilterMenu({ fields, opened, onOpen, count }: { fields: FilterField[]; opened: string | null; onOpen: (key: string | null) => void; count: string }) {
  const { translate, num } = useI18n();
  const first = fields.find((field) => field.picked.length > 0) ?? fields[0];
  if (!first) return null;
  const asked = fields.filter((field) => field.picked.length > 0).length;
  return (
    <Popover open={opened !== null} onOpenChange={(next) => onOpen(next ? first.key : null)}>
      <PopoverTrigger className="tool-btn cursor-pointer" data-set={asked > 0 ? '' : undefined}>
        <Filter size={17} />
        <span>{translate('foods.filters')}</span>
        {asked > 0 && (
          <b className="sum">
            <Rolling text={num(asked)} />
          </b>
        )}
        <ChevronDown size={14} className="caret" />
      </PopoverTrigger>
      <PopoverContent
        aria-label={translate('foods.filters')}
        className="filter-box w-[min(620px,calc(100vw-1.5rem))]"
        onOpenAutoFocus={(event) => {
          // a phone's keyboard would cover the choices: there the box waits for a tap
          if (window.matchMedia('(pointer: coarse)').matches) event.preventDefault();
        }}
      >
        <Panes fields={fields} open={fields.find((field) => field.key === opened) ?? first} onOpen={onOpen} count={count} />
      </PopoverContent>
    </Popover>
  );
}
