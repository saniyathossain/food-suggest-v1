// "Keep Pathya on your home screen": a row of the menu, there only while this browser can do it and the app is not already installed.
import { Smartphone } from '@/components/icons/page';
import { notice } from '@/lib/confirm';
import { useI18n } from '@/lib/i18n';
import { askToInstall, useInstallWay } from '@/lib/install';

export function InstallRow({ className, onDone }: Readonly<{ className: string; onDone: () => void }>) {
  const { translate, words } = useI18n();
  const way = useInstallWay();
  if (!way) return null;
  const press = () => {
    onDone();
    void (way === 'ask' ? askToInstall() : notice(words.app.installShare));
  };
  return (
    <button type="button" onClick={press} className={className}>
      <Smartphone size={18} /> {translate('app.install')}
    </button>
  );
}
