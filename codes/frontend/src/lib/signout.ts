// Signing out from wherever the reader is: the account menu, the phone's menu sheet or the account page. It says what happened, and stays
// signed in on the screen when the server could not be told (on a shared phone, "signed out" must be true).
import { toast } from '@/components/kit/toast';
import { signOut } from '@/lib/auth';
import { navigate } from '@/lib/router';

export async function leave(words: { signedOut: string; signOutFailed: string }): Promise<void> {
  if (!(await signOut())) {
    toast(words.signOutFailed, 'bad');
    return;
  }
  navigate('/');
  toast(words.signedOut);
}
