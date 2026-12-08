pragma Singleton

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell

/**
 * - Eases fuzzy searching for applications by name
 * - Guesses icon name for window class name
 */
Singleton {
    id: root
    property bool sloppySearch: Config.options?.search.sloppy ?? false
    property real scoreThreshold: 0.2
    property var substitutions: ({
        "code-url-handler": "visual-studio-code",
        "Code": "visual-studio-code",
        "gnome-tweaks": "org.gnome.tweaks",
        "pavucontrol-qt": "pavucontrol",
        "wps": "wps-office2019-kprometheus",
        "wpsoffice": "wps-office2019-kprometheus",
        "footclient": "foot",
    })
    property var regexSubstitutions: [
        {
            "regex": /^steam_app_(\d+)$/,
            "replace": "steam_icon_$1"
        },
        {
            "regex": /Minecraft.*/,
            "replace": "minecraft"
        },
        {
            "regex": /.*polkit.*/,
            "replace": "system-lock-screen"
        },
        {
            "regex": /gcr.prompter/,
            "replace": "system-lock-screen"
        }
    ]

    // Deduped list to fix double icons
    readonly property list<DesktopEntry> list: root._list
    property list<DesktopEntry> _list: []

    property var _cache: ({
            names: null,
            icons: null,
            guesses: new Map()
        })

    function _refreshList() {
        const seen = new Set();
        root._list = Array.from(DesktopEntries.applications.values).filter(app => {
            if (seen.has(app.id)) return false;
            seen.add(app.id);
            return true;
        });
        root._cache = {
            names: null,
            icons: null,
            guesses: new Map()
        };
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { Qt.callLater(root._refreshList) }
    }

    Component.onCompleted: root._refreshList()
    
    function _preppedNames() {
        const cache = root._cache;
        if (!cache.names)
            cache.names = root._list.map(a => ({
                name: Fuzzy.prepare(`${a.name} `),
                entry: a
            }));
        return cache.names;
    }

    function _preppedIcons() {
        const cache = root._cache;
        if (!cache.icons)
            cache.icons = root._list.map(a => ({
                name: Fuzzy.prepare(`${a.icon} `),
                entry: a
            }));
        return cache.icons;
    }

    function fuzzyQuery(search: string): var { // Idk why list<DesktopEntry> doesn't work
        if (root.sloppySearch) {
            const results = list.map(obj => ({
                entry: obj,
                score: Levendist.computeScore(obj.name.toLowerCase(), search.toLowerCase())
            })).filter(item => item.score > root.scoreThreshold)
                .sort((a, b) => b.score - a.score)
            return results
                .map(item => item.entry)
        }

        const found = Fuzzy.go(search, root._preppedNames(), {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
        if (found.length >= 5) return found;
        return found.concat(root._typoMatches(search, found));
    }

    function _typoMatches(search, skip) {
        const tokens = search.toLowerCase().split(/\s+/).filter(t => t.length > 0);
        if (tokens.length === 0 || tokens.every(t => t.length < 4)) return [];
        const matches = [];
        for (const entry of root._list) {
            if (skip.includes(entry)) continue;
            const words = entry.name.toLowerCase().split(/[\s\-_.:()]+/).filter(w => w.length > 0);
            let total = 0;
            for (const token of tokens) {
                const allowed = token.length < 4 ? 0 : token.length < 8 ? 1 : 2;
                let best = allowed + 1;
                for (const word of words) {
                    if (word.startsWith(token)) {
                        best = 0;
                        break;
                    }
                    best = Math.min(best, Levendist.typoDistance(token, word), Levendist.typoDistance(token, word.slice(0, token.length)));
                }
                if (best > allowed) {
                    total = -1;
                    break;
                }
                total += best;
            }
            if (total >= 0) matches.push({ entry: entry, total: total });
        }
        return matches.sort((a, b) => a.total - b.total || a.entry.name.localeCompare(b.entry.name)).map(m => m.entry);
    }

    function iconExists(iconName) {
        if (!iconName || iconName.length == 0) return false;
        return (Quickshell.iconPath(iconName, true).length > 0) 
            && !iconName.includes("image-missing");
    }

    function getReverseDomainNameAppName(str) {
        return str.split('.').slice(-1)[0]
    }

    function getKebabNormalizedAppName(str) {
        return str.toLowerCase().replace(/\s+/g, "-");
    }

    function getUndescoreToKebabAppName(str) {
        return str.toLowerCase().replace(/_/g, "-");
    }

    function guessIcon(str) {
        const guesses = root._cache.guesses;
        const key = str ?? "";
        const cached = guesses.get(key);
        if (cached !== undefined)
            return cached;
        const icon = root._guessIcon(str);
        guesses.set(key, icon);
        return icon;
    }

    function _guessIcon(str) {
        if (!str || str.length == 0) return "image-missing";

        // Quickshell's desktop entry lookup
        const entry = DesktopEntries.byId(str);
        if (entry) return entry.icon;

        // Normal substitutions
        if (substitutions[str]) return substitutions[str];
        if (substitutions[str.toLowerCase()]) return substitutions[str.toLowerCase()];

        // Regex substitutions
        for (let i = 0; i < regexSubstitutions.length; i++) {
            const substitution = regexSubstitutions[i];
            const replacedName = str.replace(
                substitution.regex,
                substitution.replace,
            );
            if (replacedName != str) return replacedName;
        }

        // Icon exists -> return as is
        if (iconExists(str)) return str;


        // Simple guesses
        const lowercased = str.toLowerCase();
        if (iconExists(lowercased)) return lowercased;

        const reverseDomainNameAppName = getReverseDomainNameAppName(str);
        if (iconExists(reverseDomainNameAppName)) return reverseDomainNameAppName;

        const lowercasedDomainNameAppName = reverseDomainNameAppName.toLowerCase();
        if (iconExists(lowercasedDomainNameAppName)) return lowercasedDomainNameAppName;

        const kebabNormalizedGuess = getKebabNormalizedAppName(str);
        if (iconExists(kebabNormalizedGuess)) return kebabNormalizedGuess;

        const undescoreToKebabGuess = getUndescoreToKebabAppName(str);
        if (iconExists(undescoreToKebabGuess)) return undescoreToKebabGuess;

        // Search in desktop entries
        const iconSearchResults = Fuzzy.go(str, root._preppedIcons(), {
            all: true,
            key: "name"
        }).map(r => {
            return r.obj.entry
        });
        if (iconSearchResults.length > 0) {
            const guess = iconSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        const nameSearchResults = root.fuzzyQuery(str);
        if (nameSearchResults.length > 0) {
            const guess = nameSearchResults[0].icon
            if (iconExists(guess)) return guess;
        }

        // Quickshell's desktop entry lookup
        const heuristicEntry = DesktopEntries.heuristicLookup(str);
        if (heuristicEntry) return heuristicEntry.icon;

        // Give up
        return "application-x-executable";
    }
}
