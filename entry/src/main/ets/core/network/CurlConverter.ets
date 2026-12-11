import {
  HTTP_METHODS,
  HttpMethod,
  KeyValueItem,
  ShortcutModel,
  createEmptyShortcut
} from '../../data/model/ShortcutModels';

export class CurlConverter {
  static parseCurl(curlCommand: string, categoryId: string): ShortcutModel {
    const cleaned = curlCommand
      .replace(/\\\r?\n/g, ' ')
      .trim();
    const tokens = CurlConverter.tokenize(cleaned);
    const shortcut = createEmptyShortcut(categoryId);

    let explicitMethod = false;
    const bodyParts: string[] = [];
    const headers: KeyValueItem[] = [];

    let i = 0;
    if (tokens.length > 0 && tokens[0].toLowerCase() === 'curl') {
      i = 1;
    }

    while (i < tokens.length) {
      const token = tokens[i];
      if ((token === '-X' || token === '--request') && i + 1 < tokens.length) {
        const m = tokens[i + 1].toUpperCase() as HttpMethod;
        if (HTTP_METHODS.includes(m)) {
          shortcut.method = m;
          explicitMethod = true;
        }
        i += 2;
      } else if ((token === '-H' || token === '--header') && i + 1 < tokens.length) {
        const rawHeader = tokens[i + 1];
        const colonIdx = rawHeader.indexOf(':');
        if (colonIdx > 0) {
          const hKey = rawHeader.substring(0, colonIdx).trim();
          const hVal = rawHeader.substring(colonIdx + 1).trim();
          if (hKey.toLowerCase() === 'authorization' && hVal.toLowerCase().startsWith('bearer ')) {
            shortcut.authType = 'bearer';
            shortcut.authToken = hVal.substring(7).trim();
          } else {
            headers.push({ key: hKey, value: hVal, enabled: true });
          }
        }
        i += 2;
      } else if (
        (token === '-d' || token === '--data' || token === '--data-raw' || token === '--data-binary' || token === '--data-urlencode') &&
        i + 1 < tokens.length
      ) {
        bodyParts.push(tokens[i + 1]);
        i += 2;
      } else if ((token === '-u' || token === '--user') && i + 1 < tokens.length) {
        const creds = tokens[i + 1];
        const idx = creds.indexOf(':');
        shortcut.authType = 'basic';
        if (idx >= 0) {
          shortcut.authUsername = creds.substring(0, idx);
          shortcut.authPassword = creds.substring(idx + 1);
        } else {
          shortcut.authUsername = creds;
        }
        i += 2;
      } else if (token === '-L' || token === '--location') {
        shortcut.followRedirects = true;
        i += 1;
      } else if ((token === '-m' || token === '--max-time') && i + 1 < tokens.length) {
        const sec = Number(tokens[i + 1]);
        if (!Number.isNaN(sec) && sec > 0) {
          shortcut.timeoutMs = Math.round(sec * 1000);
        }
        i += 2;
      } else if (!token.startsWith('-') && (token.startsWith('http://') || token.startsWith('https://'))) {
        shortcut.url = token;
        i += 1;
      } else {
        i += 1;
      }
    }

    shortcut.headers = headers;

    if (bodyParts.length > 0) {
      if (!explicitMethod) {
        shortcut.method = 'POST';
      }
      const joinedBody = bodyParts.join('&');
      shortcut.body = joinedBody;
      const trimmed = joinedBody.trim();
      if ((trimmed.startsWith('{') && trimmed.endsWith('}')) || (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        shortcut.bodyType = 'json';
      } else if (CurlConverter.hasContentType(headers, 'application/json')) {
        shortcut.bodyType = 'json';
      } else if (CurlConverter.hasContentType(headers, 'application/x-www-form-urlencoded')) {
        shortcut.bodyType = 'form';
      } else {
        shortcut.bodyType = 'raw';
      }
    }

    shortcut.name = CurlConverter.deriveNameFromUrl(shortcut.url, shortcut.method);
    return shortcut;
  }

  static toCurl(shortcut: ShortcutModel): string {
    const parts: string[] = ['curl'];
    parts.push(`-X ${shortcut.method}`);

    for (const h of shortcut.headers) {
      if (h.enabled && h.key.trim().length > 0) {
        parts.push(`-H '${CurlConverter.escapeSingleQuotes(`${h.key}: ${h.value}`)}'`);
      }
    }

    if (shortcut.authType === 'basic' && shortcut.authUsername.length > 0) {
      parts.push(`-u '${CurlConverter.escapeSingleQuotes(`${shortcut.authUsername}:${shortcut.authPassword}`)}'`);
    } else if (shortcut.authType === 'bearer' && shortcut.authToken.length > 0) {
      parts.push(`-H 'Authorization: Bearer ${CurlConverter.escapeSingleQuotes(shortcut.authToken)}'`);
    }

    if (shortcut.bodyType !== 'none' && shortcut.body.length > 0) {
      parts.push(`--data-raw '${CurlConverter.escapeSingleQuotes(shortcut.body)}'`);
    }

    let url = shortcut.url;
    const enabledQuery = shortcut.queryParams.filter((q) => q.enabled && q.key.trim().length > 0);
    if (enabledQuery.length > 0) {
      const qs = enabledQuery.map((q) => `${encodeURIComponent(q.key)}=${encodeURIComponent(q.value)}`).join('&');
      url += (url.includes('?') ? '&' : '?') + qs;
    }

    parts.push(`'${CurlConverter.escapeSingleQuotes(url)}'`);
    return parts.join(' \\\n  ');
  }

  private static tokenize(input: string): string[] {
    const tokens: string[] = [];
    let current = '';
    let inSingle = false;
    let inDouble = false;
    let escaped = false;

    for (let i = 0; i < input.length; i++) {
      const ch = input.charAt(i);
      if (escaped) {
        current += ch;
        escaped = false;
        continue;
      }
      if (ch === '\\' && !inSingle) {
        escaped = true;
        continue;
      }
      if (ch === '\'' && !inDouble) {
        inSingle = !inSingle;
        continue;
      }
      if (ch === '"' && !inSingle) {
        inDouble = !inDouble;
        continue;
      }
      if ((ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r') && !inSingle && !inDouble) {
        if (current.length > 0) {
          tokens.push(current);
          current = '';
        }
        continue;
      }
      current += ch;
    }
    if (current.length > 0) {
      tokens.push(current);
    }
    return tokens;
  }

  private static hasContentType(headers: KeyValueItem[], value: string): boolean {
    for (const h of headers) {
      if (h.key.toLowerCase() === 'content-type' && h.value.toLowerCase().includes(value)) {
        return true;
      }
    }
    return false;
  }

  private static deriveNameFromUrl(url: string, method: HttpMethod): string {
    const cleaned = url.replace(/^https?:\/\//, '');
    const slashIdx = cleaned.indexOf('/');
    if (slashIdx > 0) {
      const host = cleaned.substring(0, slashIdx);
      const path = cleaned.substring(slashIdx).split('?')[0];
      const segments = path.split('/').filter((s) => s.length > 0);
      if (segments.length > 0) {
        return `${method} ${segments[segments.length - 1]}`;
      }
      return `${method} ${host}`;
    }
    return `${method} 导入请求`;
  }

  private static escapeSingleQuotes(str: string): string {
    return str.replace(/'/g, `'\\''`);
  }
}
