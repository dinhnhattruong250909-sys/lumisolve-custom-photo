// Executed in a dedicated WKContentWorld with arguments from K12Account.
const samePage = () => window === window.top &&
  location.origin === origin && location.href === new URL(address).href;
const plain = value => (value || '').toLowerCase().normalize('NFD')
  .replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd');
const isLogin = /log[ -]?in|sign[ -]?in|dang[ _-]?nhap/;
const isOtherAccountPage = /register|sign[ -]?up|forgot|reset|change.?password|dang[ _-]?ky|quen[ _-]?mat[ _-]?khau|doi[ _-]?mat[ _-]?khau/;
const readable = input => {
  if (input.disabled || input.readOnly || input.matches(':disabled') ||
      input.closest('[hidden],[inert],[aria-hidden="true"]') || !input.getClientRects().length) return false;
  const style = getComputedStyle(input);
  return style.display !== 'none' && style.visibility === 'visible' &&
    (!input.checkVisibility || input.checkVisibility({checkOpacity:true,checkVisibilityCSS:true}));
};
const clues = input => plain([
  input.id, input.name, input.placeholder, input.autocomplete, input.getAttribute('aria-label'),
  ...Array.from(input.labels || [], label => label.textContent)
].join(' '));
const identifiesAccount = input => /user|account|login|email|phone|dien thoai|tai khoan|ten dang nhap|ten nguoi dung/.test(clues(input)) &&
  !/remember|recovery|captcha|one-time-code|ma xac nhan|otp/.test(clues(input));

function safeDestination(form) {
  if (!form) return true;
  const submitters = Array.from(form.elements).filter(el => el.type === 'submit' || el.type === 'image');
  const destinations = [form.getAttribute('action'), ...submitters.map(el => el.getAttribute('formaction'))];
  const verbs = [form.getAttribute('method'), ...submitters.map(el => el.getAttribute('formmethod'))];
  if (verbs.some(method => /^(?:get|dialog)$/i.test(method?.trim() || ''))) return false;
  try {
    return destinations.every(action => !action || new URL(action, document.baseURI).origin === origin);
  } catch {
    return false;
  }
}

function findLogin() {
  if (!samePage() || isOtherAccountPage.test(plain(location.pathname))) return null;
  const candidates = [];
  for (const secret of document.querySelectorAll('input[type="password"]')) {
    if (!readable(secret) || secret.autocomplete.includes('new-password') || isOtherAccountPage.test(clues(secret))) continue;
    const form = secret.form;
    if (!safeDestination(form)) continue;
    for (let container = form || secret.parentElement, depth = 0;
      container && container !== document.body && depth < 7;
      container = form ? null : container.parentElement, depth++) {
      const controls = form ? Array.from(form.elements) : Array.from(container.querySelectorAll('input,button,[role="button"]'));
      const passwords = controls.filter(input => input instanceof HTMLInputElement && input.type === 'password');
      if (passwords.length !== 1 || passwords[0] !== secret) continue;
      const accounts = controls.filter(input => input instanceof HTMLInputElement &&
        ['text', 'email', 'tel', 'number'].includes(input.type) && readable(input) && identifiesAccount(input));
      const explicit = accounts.filter(input => input.autocomplete.split(/\s+/).includes('username'));
      const users = explicit.length ? explicit : accounts;
      if (users.length !== 1) continue;
      const isLoginControl = controls.some(el =>
        el.matches('button,input[type="submit"],[role="button"]') && readable(el) &&
        isLogin.test(plain(el.textContent || el.value || el.getAttribute('aria-label'))));
      const currentPassword = secret.autocomplete.split(/\s+/).includes('current-password');
      if (!currentPassword && !isLoginControl && !isLogin.test(plain(location.pathname))) continue;
      candidates.push([users[0], secret]);
      break;
    }
  }
  return candidates.length === 1 ? candidates[0] : null;
}

if (!samePage()) return false;
if (locate) {
  if (findLogin()) return true;
  return await new Promise(resolve => {
    const finish = result => {
      observer.disconnect();
      clearTimeout(deadline);
      resolve(result);
    };
    const observer = new MutationObserver(() => {
      if (!samePage()) finish(false);
      else if (findLogin()) finish(true);
    });
    const deadline = setTimeout(() => finish(Boolean(findLogin())), 6500);
    observer.observe(document.documentElement, {subtree:true,childList:true,attributes:true,
      attributeFilter:['type','class','style','hidden','disabled','aria-hidden','autocomplete','name','placeholder','action','method']});
  });
}

const fields = findLogin();
if (!fields) return false;
const [account, secret] = fields;
if (secret.value || (account.value && account.value !== username)) return false;

const setValue = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
for (const field of fields) field.setAttribute('data-lumi-auth-field', '');
if (!account.value) {
  setValue.call(account, username);
  account.dispatchEvent(new Event('input', {bubbles:true}));
  account.dispatchEvent(new Event('change', {bubbles:true}));
}
const current = findLogin();
if (!current || current[1] !== secret || current[0].value !== username || secret.value) return false;
setValue.call(secret, password);
secret.dispatchEvent(new Event('input', {bubbles:true}));
secret.dispatchEvent(new Event('change', {bubbles:true}));
return true;
