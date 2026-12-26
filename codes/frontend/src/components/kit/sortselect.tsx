// A list's order: a glass key that names it, and the app's own select list under it (with a search box). On a phone only its sign shows.
import { ArrowUpDown } from '@/components/icons/page';
import { Select } from '@/components/ui/select';

export function SortSelect<Value extends string>({ value, onChange, options, label }: { value: Value; onChange: (value: Value) => void; options: { value: Value; label: string }[]; label: string }) {
  // the name starts with what is on the button (WCAG 2.5.3 label in name): "Best match, Sort" would read the wrong way round
  const chosen = options.find((option) => option.value === value)?.label;
  return (
    <Select as="menu" aria-label={chosen ? `${chosen} · ${label}` : label} value={value} onChange={(event) => onChange(event.target.value as Value)} trigger={{ className: 'tool-btn sort-key cursor-pointer', icon: <ArrowUpDown size={16} /> }}>
      {options.map((option) => (
        <option key={option.value} value={option.value}>
          {option.label}
        </option>
      ))}
    </Select>
  );
}
