local _, S = ...
local locale = GetLocale and GetLocale() or 'enUS'
local aliases = {esMX='esES', enGB='enUS', ptPT='ptBR'}
locale = aliases[locale] or locale
S.locale = locale
S.nativeFont = (locale=='zhCN' or locale=='zhTW' or locale=='koKR' or locale=='ruRU') and STANDARD_TEXT_FONT
if S.nativeFont then S.font,S.bold=S.nativeFont,S.nativeFont end
if not ({esES=true,enUS=true,frFR=true,deDE=true,itIT=true,ptBR=true,ruRU=true,koKR=true,zhCN=true,zhTW=true})[locale] then locale="enUS" S.locale=locale end

-- Only load the matching lexicon. Spanish source strings are the default for esES/esMX.
local strings = {}
function S.L(key) return strings[key] or key end
function S.lexicon(t) strings=t end
