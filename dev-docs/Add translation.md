# Add a language

How to add a language to the web application and to the server of Fierabras CMMS. The example is a language with the
code `xx` and the country `XX`.

## Web application (`frontend/`)

1. Create `frontend/src/i18n/translations/xx.ts` with the structure of `en.ts`. A key that is missing shows its English
   text.
2. In `frontend/src/i18n/i18n.ts`, add the language to:
   - `translationLoaders`, `dateLocaleLoaders` (`date-fns`) and `calendarLocaleLoaders` (FullCalendar);
   - the type `SupportedLanguage`;
   - `supportedLanguages`, with its name and its flag (imported at the top of the file).
3. If the code has a region (as `pt_br` or `zh_cn`), add it to `convertDetectedLanguage`, which otherwise keeps only the
   part before the region.

## Server (`api/`)

1. Add the language **at the end** of `api/src/main/java/com/grash/model/enums/Language.java`. The database stores its
   position: never insert or reorder values.
2. In `api/src/main/java/com/grash/utils/Helper.java`, add its case to `getLocale(Company)`.
3. Create, in `api/src/main/resources/`, from the files without a suffix:
   - `messages_xx_XX.properties`: exports, notifications and other texts;
   - `mailMessages_xx_XX.properties`: emails.
4. Optional: import templates, in `api/src/main/resources/import-templates/xx/`. Without them, the English ones are
   used.

## Limits

- The imports recognize the values of states, priorities and yes/no in a few languages only: see
  [Known limitations](Differences%20from%20Atlas%20CMMS.md#9-known-limitations).
- `mobile/` and `home/` have their own translations and are outside the scope of the fork.

Send the change as a pull request to this repository.
