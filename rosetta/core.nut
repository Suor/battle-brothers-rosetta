local Array = ::std.Array, Table = ::std.Table, Re = ::std.Re, Str = ::std.Str;
local Log = ::std.Debug.with({prefix = "rosetta: "});
local Stats = Log.noop();
local Warn = Log.with({level = "warning"});
local Debug = Log.noop();
local def = ::Rosetta;

Table.extend(def, {
    active = null
    langs = {}
    function addLang(_key, _desc) {
        if (_key in langs) throw "Language " + _key + " is already registered";
        langs[_key] <- _desc;
        if (_desc.detect()) activate(_key);
    }
    function activate(_lang) {
        active = _lang;
        // TODO: return en Name and Tooltip before dropping cache
        perksCache = {}; // Empty cache
    }

    maps = {}
    newerWarned = {}
    nsKnown = {vanilla = true}
    nsUsed = {}  // namespace -> where it's first met
    pending = []
    function add(_def, _cond, _pairs = null) {
        if (_pairs == null) {
            _pairs = _cond;
            _cond = null;
        }
        local lang = _def.lang, mod = _def.mod;
        if (!::Hooks.hasMod(mod.id)) {
            // A mod may add its pairs before registering itself, recheck once all mods are registered
            if (pending != null) {
                pending.push([_def, _cond, _pairs]);
                return;
            }
            Log.log("Skipping " + lang + " pairs for " + mod.id + ", it's not installed");
            return;
        }
        local installed = ::Hooks.getMod(mod.id).getVersion();
        if (_cmpVersion(installed, mod.version) > 0 && !(mod.id + lang in newerWarned)) {
            newerWarned[mod.id + lang] <- true;
            Warn.log(format("%s pairs are for %s %s, installed %s is newer",
                lang, mod.id, mod.version.tostring(), installed.tostring()));
        }
        if (_cond != null && !_versionMatches(installed, _cond, mod.id)) {
            Log.log("Skipping " + _pairs.len() + " " + lang + " pairs in " + mod.id + " for " + _cond);
            return;
        }
        Log.log("Adding " + _pairs.len() + " " + lang + " pairs in " + _def.mod.id);
        if (!(lang in langs))
            throw "Please register your language with ::Rosetta.addLang(" + lang + ", ...) first";

        if (!(lang in maps)) {
            // nsStrs and forms are by namespace
            maps[lang] <- {strs = {}, ids = {}, rules = {}, nsStrs = {}, forms = {}, pieces = {}};
        }
        local strs = maps[lang].strs, ids = maps[lang].ids, rules = maps[lang].rules;
        local nsStrs = maps[lang].nsStrs, forms = maps[lang].forms;
        local defNs = _parseNs(Table.get(_def, "ns", ""), [mod.id]);
        foreach (ns in split(Table.get(_def, "ns", ""), " ")) if (ns[0] != '+') nsKnown[ns] <- true;
        foreach (pair in _pairs) {
            if (!validatePair(lang, pair)) continue;

            local ns = _parseNs(Table.get(pair, "ns", ""), defNs);
            foreach (name in ns) {
                if (!(name in nsUsed)) nsUsed[name] <- lang + " pairs for " + mod.id;
            }
            local mode = Table.get(pair, "mode", "str");
            if (mode == "pattern" || "plural" in pair || "split" in pair) {
                local key = _ruleKey(pair.en);
                if (!(key in rules)) rules[key] <- [];
                rules[key].push(makeRule(lang, pair, ns));
            } else {
                // Forms are seen only within a namespace, so each names them as it likes
                local f = formsOf(lang, pair);
                if ("en" in pair && f.len() > 0) _addToNs(forms, ns, pair.en, f);
                if (!(lang in pair)) continue; // A forms only pair doesn't translate the string itself
                if ("id" in pair) ids[pair.id] <- pair[lang];
                if ("en" in pair) {
                    strs[pair.en] <- pair[lang];
                    _addPieces(maps[lang].pieces, pair.en, pair[lang]);
                    _addToNs(nsStrs, ns, pair.en, pair[lang]);
                }
            }
        }

        // Log stats
        if (Stats.enabled) {
            local rulesNum = Array.sum(Table.values(rules).map(@(v) v.len()));
            Stats.log(ids.len() + " ids, " + strs.len() + " strings, " + rulesNum + " rules.");
            if (rules.len() > 0) {
                local ruleCounts = Table.mapValues(rules, @(k, v) v.len());
                local limit = Array.nlargest(3, Table.values(ruleCounts)).top();
                Stats.log("most used keys", ruleCounts, {filter = @(k, v) k == "" || v >= limit});
            }
        }
    }
    // "+a b" adds to the _base namespaces, "a b" replaces them
    function _parseNs(_str, _base) {
        if (_str == "") return _base;
        if (_str[0] != '+') return split(_str, " ");
        local ret = clone _base;
        ret.extend(split(_str.slice(1), " "));
        return ret;
    }
    function checkNs() {
        foreach (ns, where in nsUsed) {
            if (!(ns in nsKnown) && !::Hooks.hasMod(ns))
                Warn.log("Unknown namespace " + ns + " in " + where);
        }
        nsUsed = {};
    }
    function _addToNs(_map, _ns, _en, _val) {
        foreach (ns in _ns) {
            if (!(ns in _map)) _map[ns] <- {};
            _map[ns][_en] <- _val;
        }
    }
    function _findInNs(_map, _ns, _en, _form = null) {
        foreach (ns in _ns) {
            if (!(ns in _map) || !(_en in _map[ns])) continue;
            local val = _map[ns][_en];
            if (_form == null) return val;
            if (_form in val) return val[_form];
        }
        return null;
    }
    function addPending() {
        local list = pending;
        pending = null;
        foreach (args in list) add(args[0], args[1], args[2]);
    }
    function checkVersion(_def) {
        if (_cmpVersion(def.Version, _def.min_rosetta) >= 0) return true;
        ::logError(format("%s %s pairs need Rosetta %s or newer, %s is installed",
            _def.mod.id, _def.lang, _def.min_rosetta, def.Version));
        return false;
    }

    condRe = regexp(@"^([<>!=]=?)\s*([^\s]+)$")
    function _versionMatches(_installed, _cond, _modId) {
        foreach (part in split(_cond, ",")) {
            part = strip(part);
            local m = condRe.capture(part);
            if (m == null) throw "Bad version condition '" + _cond + "' for " + _modId;
            local op = part.slice(m[1].begin, m[1].end);
            local cmp = _cmpVersion(_installed, part.slice(m[2].begin, m[2].end));
            local ok = op == "<" ? cmp < 0 : op == "<=" ? cmp <= 0 : op == ">" ? cmp > 0
                : op == ">=" ? cmp >= 0 : op == "!=" ? cmp != 0 : cmp == 0;
            if (!ok) return false;
        }
        return true;
    }
    // Prerelease and build metadata are ignored
    function _cmpVersion(_a, _b) {
        // Adam's hooks mods are registered with a float version
        if (typeof _a == "float" || typeof _a == "integer") return _a <=> _b.tofloat();
        local a = _versionParts(_a.tostring()), b = _versionParts(_b.tostring());
        local n = a.len() > b.len() ? a.len() : b.len();
        for (local i = 0; i < n; i++) {
            local x = i < a.len() ? a[i] : 0, y = i < b.len() ? b[i] : 0;
            if (x != y) return x <=> y;
        }
        return 0;
    }
    function _versionParts(_v) {
        local m = regexp(@"^[\d.]+").search(_v);
        return m == null ? [] : split(_v.slice(m.begin, m.end), ".").map(@(p) p.tointeger());
    }
    function validatePair(_lang, _pair) {
        if (!("en" in _pair) && !("id" in _pair))
            throw "No en nor id in Rosetta pair: " + Log.pp(_pair);

        local langDef = langs[_lang];

        if (Table.get(_pair, "mode") == "pattern" || "plural" in _pair) {
            if ("id" in _pair) throw "Can't use mode=\"pattern\" or plural with id";
        }

        if ("plural" in _pair) {
            local empty = false;
            foreach (n in langDef.plural.forms) {
                local key = "n" + n;
                if (!(key in _pair)) throw "No " + key + " in Rosetta pair: " + Log.pp(_pair);
                if (_pair[key] == "") empty = true;
            }
            if (empty) {
                Warn.log("untranslated plural pair en = " + _pair.en + ", skipping");
                return false;
            }
        }
        else if ("split" in _pair || "use" in _pair) {
            return true;
        }
        else {
            if (!(_lang in _pair)) {
                if (formsOf(_lang, _pair).len() > 0) return true;
                throw "No " + _lang + " in Rosetta pair: " + Log.pp(_pair);
            }
            if (_pair[_lang] == "") {
                local ident = "en" in _pair ? "en = " + _pair.en : "id = " + _pair.id;
                Warn.log("untranslated pair with " + ident + ", skipping");
                return false; // Not loading pairs with empty translations
            }
        }

        return true;
    }

    // img + imgtooltip + reforged refs + bbcode + HTML entities + HTML tags
    tagsRe = regexp(@"\[img[^\]]*\][^\[]+\[/img\w*\]|\[[0-9=]+\][^\[]+\.png\[/[0-9=]+\]|\[[^\]]+]|&\w+;|<[^>]+>")
    // drop partial words adjacent to patterns
    patternKeyRe = regexp(@"([\w!-;=?-~]*)<\w+:(\w+)>([\w!-;=?-~]*)")
    stop = (function () {
        local set = {};
        foreach (w in split("a the of in at to as is be are do has have having not and or"
                          + " it  it's its this that he she his her him ah eh , .", " "))
            set[w] <- true;
        return set;
    })()
    function _stripTags(_str) {
        return Re.replace(_str, tagsRe, " ");
    }
    function _ruleKey(_pat) {
        local str = Re.replace(_pat, patternKeyRe, function (_prefix, _sub, _suffix) {
            return _sub == "tag" || Str.endswith(_sub, "_tag")
                ? (_prefix || "") + " " + (_suffix || "") : "";
        })
        return resume _iterKeys(str);
    }
    // TODO: return longer words first
    function _iterKeys(_str) {
        local words = split(strip(_stripTags(_str).tolower()), " \n")
        // skip stop words, numbers and control chars
        foreach (w in words) if (!(w in stop) && (w[0] > ' ' && w[0] < '0' || w[0] > '9')) yield w;
        yield "";
    }

    patternRe = regexp(@"([^<]+)|<(\w+):(\w+)>")
    replacePartRe = regexp(@"[^<]+|<\w+(?::\w+\??)?>")
    subRes = (function () {
        local open = @"\[[^\]]+\]", close = @"\[/[^\]]+\]";
        local res = {
            int = @"[+\-]?\d+"
            val = @"[+\-]?(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?%?"
            word = @"[^ \t\n,.:;!\[\]()]+"
            str = @"[^\[\]]*" // Not used in matchParts() because of a buggy regexp engine
            line = @"[^\n]*(?:\n|$)" // Eats trailing \n so the next part starts after it
            tag = open
            img = @"\[img\][^\]]+\[/img\]"
        }
        foreach (key in ["int" "val" "str"])
            res[key + "_tag"] <- open + res[key] + close;

        return Table.mapValues(res, @(k, v) regexp(v));
    })()
    function formsOf(_lang, _pair) {
        return Table.filter(_pair, @(k, _) k[0] == 'f' && k != _lang);
    }
    function makeRule(_lang, _pair, _ns) {
        local rule = clone _pair;
        rule.ns <- _ns;
        rule.parts <- parsePattern(_pair.en);
        // Q: maybe still need original string outs for debugging?
        foreach (key, val in _pair) {
            if (key == _lang || key.len() == 2 && key[0] == 'n' && key != "ns")
                rule[key] <- parseReplacement(val);
        }
        validateRule(_lang, rule);
        return rule;
    }
    function parsePattern(_pat) {
        return Re.all(_pat, patternRe).map(
            @(p) p[0] && p[0] != "" ? p[0] : {name = p[1], sub = p[2]})
    }
    function parseReplacement(_str) {
        return Re.all(_str, replacePartRe).map(function (part) {
            if (part[0] != '<') return part;
            local fields = split(part.slice(1, -1), ":");
            return {name = fields[0], flags = fields.len() == 2 ? fields[1] : null};
        });
    }
    RuleErr = Log.with({prefix = " in ", filter = @(k, _) k.len() == 2 || k == "mode" || k == "plural"})
    function validateRule(_lang, _rule) {
        local labels = {};
        foreach (p in _rule.parts) {
            if (typeof p != "table") continue;
            if (p.name in labels)
                throw format("Duplicate capture '%s' in 'en'", p.name) + RuleErr.pp(_rule);
            labels[p.name] <- true;
        }

        if ("plural" in _rule && !(_rule.plural in labels)) {
            throw "Plural label is not in 'en'" + RuleErr.pp(_rule);
        }

        foreach (i, part in _rule.parts) {
            if (typeof part == "string") continue;
            if (!(part.sub in subRes)) {
                throw format("Label type '%s' is not supported", part.sub) + RuleErr.pp(_rule);
            }
            local prev = i > 0 ? _rule.parts[i-1] : null;
            if (part.sub == "str" && typeof prev == "table" && prev.sub == "str") {
                throw "Two :str next to each other not allowed" + RuleErr.pp(_rule);
            }
        }

        foreach (key, val in _rule) {
            local isN = key.len() == 2 && key[0] == 'n' && key != "ns";
            if (key != _lang && !isN) continue; // output keys
            foreach (p in val) {
                if (typeof p == "table" && !(p.name in labels)) {
                    throw format("Label '%s' is in '%s' but not in 'en'", p.name, key) + RuleErr.pp(_rule);
                }
                if (typeof p != "table" || p.flags == null || p.flags == "t?") continue;
                if (p.flags.find("?") != null) {
                    throw format("Only :t may have '?', not ':%s'", p.flags) + RuleErr.pp(_rule);
                }
            }
        }
    }

    wordRe = regexp(@"[a-zA-Z][a-zA-Z]")
    nonAsciiRe = regexp(@"[^\c -~]")
    junkRe = regexp(@"Reforged|MSU Dummy Player Background|MSU|SendLog|%\w+%")
    function _clean(_str) {
        return strip(_stripTags(Re.replace(_str, junkRe, "")))
    }
    function _isInteresting(_str) {
        // if (nonAsciiRe.search(_str) || !wordRe.search(_str)) return false;
        return wordRe.search(_clean(_str))
    }
    asciiRe = regexp(@"[ -~]+")
    function _strKeys(_str) {
        local full = _clean(_str);
        if (!wordRe.search(full)) return [];
        // Split with non-ascii parts in case a string is partially translated
        return Re.all(Re.replace(full, @"\d+", "1"), asciiRe)
    }

    keysSeen = {}
    stats = {hits = 0, misses = 0, rule_hits = 0, rule_uses = 0}
    ruleUseKeys = {}
    function tap(_str, _id, _value, _rule = false) {
        if (Stats.enabled) {
            local statsKey = _value ? (_rule ? "rule_hits" : "hits") : "misses";
            stats[statsKey]++;
        }

        if (_value) {
            Debug.log("translate str=" + _str + " TO " + _value + (_id ? " id=" + _id : ""));
            return _value;
        } else if (Log.enabled) {
            // local anyNew = false, logIt = !_value && Log.enabled && _isInteresting(_str);
            foreach (key in _strKeys(_str)) {
                if (key in keysSeen) continue;
                keysSeen[key] <- true;
                Log.log("NOT FOUND " + _str);
                break;
            }
        }

        return _str;
    }
    failsSeen = {}
    function translate(_str, _id = null, _skip_rule = null) {
        return _translate(_str, _id, _skip_rule, null);
    }
    function _translate(_str, _id, _skip_rule, _memo) {
        if (active == null) return _str;
        if (type(_str) != "string") return _str;

        Debug.log("TRANSLATING", _str)

        local ret = null, amap = maps[active];
        if (_id != null && _id in amap.ids) ret = amap.ids[_id];
        else if (_str in amap.strs) ret = amap.strs[_str];
        if (ret && ret != "") return tap(_str, _id, ret);

        if (Stats.enabled) {
            if (stats.rule_uses > 0 && stats.rule_uses % 100 == 0) {
                Stats.log("stats", stats);
                if (ruleUseKeys.len() > 0) {
                    local limit = Array.nlargest(3, Table.values(ruleUseKeys)).top();
                    Stats.log("most used keys", ruleUseKeys, {filter = @(k, v) k == "" || v >= limit});
                }
            }
            stats.rule_uses++;
        }
        // Look for pattern
        local isWhole = _memo == null; // Not a capture of some pattern
        if (isWhole) _memo = {};
        // TODO: think of rules priority, now it's mixed whichever gets the first key,
        //       then added order
        foreach (key in _iterKeys(_str)) {
            foreach (rule in Table.get(amap.rules, key, [])) {
                if (rule == _skip_rule) continue; // Protect against split rule stack overflow
                                                  // TODO: nicer way to do this?
                if (Stats.enabled) {
                    if (key in ruleUseKeys) ruleUseKeys[key]++; else ruleUseKeys[key] <- 1;
                }
                Debug.log("rule", rule);
                local matches = matchParts(_str, rule.parts);
                Debug.log("matches", matches);
                if (!matches) continue;

                local ret = useRule(rule, _str, matches, _memo);
                if (ret == null) {
                    if (Log.enabled && !(_str in failsSeen)) {
                        failsSeen[_str] <- true;
                        Log.log("partial fail for " + _str, rule);
                    }
                    continue;
                }
                return tap(_str, _id, ret, true)
            }
        }
        // Not for captures: :t would take a partial translation for a full one
        if (isWhole) ret = _translatePieces(_str, amap);
        return tap(_str, _id, ret, true);
    }
    function useRule(_rule, _str, _matches, _memo) {
        if ("split" in _rule) {
            return useSplit(_rule, _rule.split, _str, _memo);
        } else if ("use" in _rule) {
            return _rule.use(_str, _matches);
        } else {
            local to = "plural" in _rule ? "n" + plural(_matches[_rule.plural]) : active;
            local ret = "";
            foreach (p in _rule[to]) {
                if (typeof p == "string") {
                    ret += p;
                } else {
                    local t = _matches[p.name];
                    if (p.flags == "t" || p.flags == "t?") {
                        local own = _findInNs(maps[active].nsStrs, _rule.ns, t);
                        if (own != null) {
                            ret += own;
                            continue;
                        }
                        // Rules retried on the same tail would redo its translation exponentially
                        if (!(t in _memo)) _memo[t] <- _translate(t, null, null, _memo);
                        local tt = _memo[t];
                        if (tt == t && p.flags == "t" && _isInteresting(t)) return null;
                        Debug.log("not from its namespace " + t, _rule);
                        t = tt;
                    } else if (p.flags != null && p.flags[0] == 'f') {
                        t = _findInNs(maps[active].forms, _rule.ns, t, p.flags);
                        if (t == null) return null;
                    }
                    ret += t;
                }
            }
            return ret;
        }
    }
    function useSplit(_rule, _sep, _str, _memo = null) {
        local self = this;
        return Str.join(_sep, Str.split(_sep, _str).map(@(p) self._translate(p, null, _rule, _memo)));
    }
    // Using single Re.replace() would be far less verbose, unforturnately Squirrel's regex engine
    // doesn't backtrack across :str + an anchor. Regex simply does not match.
    // So we walk here manually for :str. As a bonus this is alse twice as fast.
    function matchParts(_str, _parts) {
        local pos = 0, matches = {};
        local sn = _str.len();
        for (local i = 0; i < _parts.len(); i++) {
            local p = _parts[i];
            if (typeof p == "string") {
                local pn = p.len();
                if (pos + pn > sn || _str.slice(pos, pos + pn) != p) return null;
                pos += pn;
            } else if (p.sub == "line" && pos == sn) {
                // the engine's regexp never matches at the end of input, even an empty one
                matches[p.name] <- "";
            } else if (p.sub != "str") {
                local re = subRes[p.sub];
                local m = re.search(_str, pos);
                if (m == null || m.begin != pos) return null;
                matches[p.name] <- _str.slice(m.begin, m.end);
                pos = m.end;
            } else {
                if (i == _parts.len() - 1) {
                    matches[p.name] <- _str.slice(pos);
                    return matches;
                }
                local next = _parts[i + 1], re;
                if (typeof next == "table") {
                    assert(next.sub != "str", "Should be prevented by rule validation")
                    re = subRes[next.sub];
                }

                local np = pos, m;
                while (true) {
                    // We look matches from left to right, this makes <...:str> non-greedy
                    if (typeof next == "string") {
                        np = _str.find(next, np);
                        if (np == null) return null;
                        m = {begin = np, end = np + next.len()}
                    } else {
                        m = re.search(_str, np);
                        if (!m) return null;
                        np = m.begin;
                    }

                    local tailMatches = matchParts(_str.slice(m.end), _parts.slice(i + 2));
                    if (tailMatches) {
                        matches[p.name] <- _str.slice(pos, np);
                        if (typeof next != "string")
                            matches[next.name] <- _str.slice(m.begin, m.end);
                        return Table.extend(matches, tailMatches)
                    }
                    np++;
                }
                return null;
            }
        }
        return pos == sn ? matches : null;
    }
    function plural(_s) {
        local n;
        _s = Str.replace(_s, ",", ""); // thousands separators
        try {n = _s.tointeger()}
        catch (err) {
            try {n = strip(_stripTags(_s)).tointeger()}
            catch (err) {
                ::logWarning("rosetta: ERROR failed to convert to number: " + err);
                return langs[active].plural.fallback;
            }
        }
        return langs[active].plural.choose(n);
    }

    // Pieces of a text, translated on their own when the whole text is unknown
    function _addPieces(_map, _en, _to) {
        local en = _splitPieces(_en), to = _splitPieces(_to);
        if (en.len() == 1 || en.len() != to.len()) return;
        for (local i = 1; i < en.len(); i += 2) {
            if (en[i] != to[i]) return;
        }
        for (local i = 0; i < en.len(); i += 2) {
            local key = strip(en[i]), val = strip(to[i]);
            if (key.find(" ") == null) continue; // Single words are too ambiguous
            if (val != "" && val != key) _map[key] <- val;
        }
    }
    // Translates the pieces it knows, returns null if these are less than a quarter of the text
    function _translatePieces(_str, _amap) {
        local pieces = _splitPieces(_str);
        if (pieces.len() == 1) return null;
        local ret = "", known = 0, total = 0, missed = [];
        foreach (i, piece in pieces) {
            local key = i % 2 == 0 ? strip(piece) : ""; // Odd ones are separators
            if (key != "") {
                local val = key in _amap.strs ? _amap.strs[key] : Table.get(_amap.pieces, key);
                if (val != null) {
                    piece = Str.replace(piece, key, val, 1); // Keeps spaces around
                    known += key.len();
                } else {
                    missed.push(key);
                }
                total += key.len();
            }
            ret += piece;
        }
        if (known < total * 0.25) return null; // Mostly English anyway, don't mix languages
        foreach (key in missed) tap(key, null, null); // Log missing pieces
        return ret;
    }
    // Lines, template alternatives {a | b} and speech. A bar goes with spaces to skip [Text|Link]
    pieceSeps = ["\n" "{" " | " "}" "%SPEECH_ON%" "%SPEECH_START%" "%SPEECH_OFF%"]
    // Returns [piece, sep, piece, ..., sep, piece]
    function _splitPieces(_str) {
        local ret = [], pos = 0, found = pieceSeps.map(@(sep) _str.find(sep));
        while (true) {
            local first = null;
            foreach (i, sep in pieceSeps) {
                if (found[i] != null && found[i] < pos) found[i] = _str.find(sep, pos);
                if (found[i] != null && (first == null || found[i] < found[first])) first = i;
            }
            if (first == null) break;
            ret.push(_str.slice(pos, found[first]));
            ret.push(pieceSeps[first]);
            pos = found[first] + pieceSeps[first].len();
        }
        ret.push(_str.slice(pos));
        return ret;
    }

    function translateTooltip(_tooltip) {
        if (_tooltip == null) return null;
        local self = this;
        return _tooltip.map(function (item) {
            if ("text" in item) item.text = self.translate(item.text);
            if ("children" in item) item.children = self.translateTooltip(item.children);
            return item;
        });
    }
    coloredRe = regexp(@"^(\[color=[^\]]*\])(.*)(\[/color\])$")
    function translateVar(_value) {
        if (typeof _value != "string") return _value;
        local m = coloredRe.capture(_value);
        if (m == null) return translate(_value);
        local part = @(i) _value.slice(m[i].begin, m[i].end);
        return part(1) + translate(part(2)) + part(3);
    }
    perksCache = {}
    function translatePerk(_perk) {
        if (_perk == null) return _perk;
        if (_perk in perksCache) return _perk;// perksCache[_perk];
        // local perk = clone _perk;
        local stash = {Name = _perk.Name, Tooltip = _perk.Tooltip};
        _perk.Name <- translate(_perk.Name);
        _perk.Tooltip = translate(_perk.Tooltip, "perk:" + _perk.ID + ".Tooltip");
        perksCache[_perk] <- stash;
        return _perk;
    }
    function translatePerkTree(_perks) {
        return _perks.map(@(row) row.map(@(p) ::Rosetta.translatePerk(p)));
    }
})
def._ <- def.translate.bindenv(def); // Make it usable in map()

