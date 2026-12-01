import { PermissionEntity, PermissionRoot, Role } from '../models/owns/role';
import { getErrorMessage } from './api';

const permissionRoots: PermissionRoot[] = [
  'viewPermissions',
  'viewOtherPermissions',
  'createPermissions',
  'editOtherPermissions',
  'deleteOtherPermissions'
];

/**
 * Same rule as the backend (INC-02, D-6/D-11): a role can be granted, assigned, edited or deleted by a user only if
 * each of its five permission sets is within the same set of the user's role.
 */
export const isRoleWithin = (role: Role, owner: Role): boolean =>
  !!role &&
  !!owner &&
  permissionRoots.every((root) =>
    (role[root] ?? []).every((entity) => owner[root]?.includes(entity))
  );

/**
 * Same rule as the backend (INC-02, D-21): a user manages another user (role, password, disabling) only if the
 * other user is not the company owner and their current role is within the manager's.
 */
export const canManageUser = (
  target: { id: number; ownsCompany: boolean; role: Role },
  manager: { id: number; role: Role }
): boolean =>
  !!target &&
  !!manager &&
  (target.id === manager.id ||
    (!target.ownsCompany && isRoleWithin(target.role, manager.role)));

// Stable codes of the role errors sent by the API (INC-02, R-10) and the message of each one
const roleErrorKeys: Record<string, string> = {
  ROLE_SUPERIOR: 'role_superior_forbidden',
  SETTINGS_REQUIRED: 'role_settings_required',
  ROLE_NOT_IN_COMPANY: 'role_not_in_company',
  ROLE_DEFAULT: 'role_default_forbidden',
  ROLE_IN_USE: 'role_delete_has_users',
  ROLE_VERSION_STALE: 'role_changed_by_other'
};

/**
 * Translated message for a failed role operation (INC-02, R-10): the code sent by the API tells which rule
 * rejected it; without a known code, the message of the server, or the fallback.
 */
export const roleErrorMessage = (
  error: any,
  t: (key: string) => string,
  fallback: string
): string => {
  let code: string;
  try {
    code = JSON.parse(error.message)?.code;
  } catch {
    code = undefined;
  }
  return roleErrorKeys[code]
    ? t(roleErrorKeys[code])
    : getErrorMessage(error, fallback);
};

export const holdsPermission = (
  owner: Role,
  root: PermissionRoot,
  entity: PermissionEntity
): boolean => owner?.[root]?.includes(entity) ?? false;

/**
 * Access to the settings screens (RF-07): the role needs both view and edit on settings. View alone lets its users
 * accept and reject requests, without opening the settings.
 */
export const canManageSettings = (role: Role): boolean =>
  holdsPermission(role, 'viewPermissions', PermissionEntity.SETTINGS) &&
  holdsPermission(role, 'editOtherPermissions', PermissionEntity.SETTINGS);

const allPermissionEntities = Object.values(PermissionEntity);

const viewPermissionsExcluded = [PermissionEntity.SETTINGS];
const editOtherPermissionsExcluded = [
  PermissionEntity.PEOPLE_AND_TEAMS,
  PermissionEntity.CATEGORIES,
  PermissionEntity.SETTINGS
];
const createPermissionsExcluded = [
  PermissionEntity.PEOPLE_AND_TEAMS,
  PermissionEntity.CATEGORIES,
  PermissionEntity.SETTINGS
];
const deleteOtherPermissionsExcluded = [
  PermissionEntity.WORK_ORDERS,
  PermissionEntity.PREVENTIVE_MAINTENANCES,
  PermissionEntity.LOCATIONS,
  PermissionEntity.ASSETS,
  PermissionEntity.PARTS_AND_MULTIPARTS,
  PermissionEntity.PURCHASE_ORDERS,
  PermissionEntity.METERS,
  PermissionEntity.VENDORS_AND_CUSTOMERS,
  PermissionEntity.CATEGORIES,
  PermissionEntity.FILES,
  PermissionEntity.PEOPLE_AND_TEAMS,
  PermissionEntity.SETTINGS
];
const viewOtherPermissionsExcluded = [PermissionEntity.SETTINGS];

export const defaultPermissions: Record<PermissionRoot, PermissionEntity[]> = {
  viewPermissions: allPermissionEntities.filter(
    (permission) => !viewPermissionsExcluded.includes(permission)
  ),
  editOtherPermissions: allPermissionEntities.filter(
    (permission) => !editOtherPermissionsExcluded.includes(permission)
  ),
  createPermissions: allPermissionEntities.filter(
    (permission) => !createPermissionsExcluded.includes(permission)
  ),
  viewOtherPermissions: allPermissionEntities.filter(
    (permission) => !viewOtherPermissionsExcluded.includes(permission)
  ),
  deleteOtherPermissions: allPermissionEntities.filter(
    (permission) => !deleteOtherPermissionsExcluded.includes(permission)
  )
};
