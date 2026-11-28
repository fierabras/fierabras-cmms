import { apiUrl } from '../config';
import { verify } from './jwt';

type Options = RequestInit & { raw?: boolean; headers?: HeadersInit };

// P-31: told when a request fails because the session ended (App sets it)
let onSessionExpired: () => void = () => {};

export const setSessionExpiredHandler = (handler: () => void) => {
  onSessionExpired = handler;
};

/**
 * P-31: whether a failed request that carried the session token failed because the session ended: the API answers
 * 401 to a disabled user, and the token itself tells whether it expired. Only the first failed request of the stored
 * token says so, because the handler removes it.
 */
const isSessionExpired = async (
  response: Response,
  authorization: string | null
): Promise<boolean> => {
  if (!authorization) return false;
  const token = authorization.replace('Bearer ', '');
  const expired = response.status === 401 || !(await verify(token));
  return expired && localStorage.getItem('accessToken') === token;
};

function api<T>(url: string, options: Options): Promise<T> {
  const init = { headers: authHeader(false), ...options };
  const authorization = new Headers(init.headers).get('Authorization');
  return fetch(url, init).then(
    async (response) => {
      if (!response.ok) {
        if (await isSessionExpired(response, authorization))
          onSessionExpired();
        // The HTTP status travels with the body so callers can tell errors apart (e.g. 403 vs 409)
        throw new Error(
          JSON.stringify({
            ...(await response.json()),
            status: response.status
          })
        );
      }
      if (options?.raw) return response as unknown as Promise<T>;
      return response.json() as Promise<T>;
    }
  );
}

function get<T>(url, options?: Options) {
  return api<T>(apiUrl + url, options);
}

function post<T>(url, data, options?: Options, isNotJson?: boolean) {
  return api<T>(apiUrl + url, {
    ...options,
    method: 'POST',
    body: isNotJson ? data : JSON.stringify(data)
  });
}

function patch<T>(url, data, options?: Options) {
  return api<T>(apiUrl + url, {
    ...options,
    method: 'PATCH',
    body: JSON.stringify(data)
  });
}

function deletes<T>(url, options?: Options) {
  return api<T>(apiUrl + url, { ...options, method: 'DELETE' });
}

export function authHeader(publicRoute: boolean): HeadersInit {
  // return authorization header with jwt token
  let accessToken = localStorage.getItem('accessToken');

  if (!publicRoute && accessToken) {
    return {
      Authorization: 'Bearer ' + accessToken,
      Accept: 'application/json',
      'Content-Type': 'application/json'
    };
  } else {
    return {
      Accept: 'application/json',
      'Content-Type': 'application/json'
    };
  }
}

export const getErrorMessage = (
  error: any,
  defaultMessage?: string
): string => {
  try {
    const parsed = JSON.parse(error.message);
    return parsed?.message ?? error.message ?? defaultMessage;
  } catch {
    return error.message ?? defaultMessage;
  }
};

export default { get, patch, post, deletes };
