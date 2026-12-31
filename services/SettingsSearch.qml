pragma Singleton

import QtQuick
import Quickshell
import qs.services
import "settingsSynonyms.js" as Synonyms

Singleton {
    id: root

    readonly property var weights: ({ title: 100, section: 45, words: 40, options: 35, page: 25, key: 22 })
    readonly property real synonymFactor: 0.85
    readonly property real typoFactor: 0.6
    readonly property real cutoff: 0.25
    readonly property real blockedPenalty: 8

    readonly property var englishByText: {
        const map = {};
        [Translation.generatedTranslations, Translation.translations].forEach(table => {
            Object.keys(table ?? {}).forEach(key => {
                const text = Translation.tr(key);
                if (text !== key)
                    map[text] = (map[text] ? map[text] + " " : "") + key;
            });
        });
        return map;
    }

    function simplify(text) {
        return String(text ?? "").replace(/([a-z0-9])([A-Z])/g, "$1 $2").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }

    function stem(word) {
        if (word.length < 5)
            return word;
        if (/[oa]es$/.test(word))
            return word.slice(0, -3) + "ao";
        return /[^s]s$/.test(word) ? word.slice(0, -1) : word;
    }

    function splitWords(text) {
        return root.simplify(text).split(/[\s_\-.:,;\/\\()\[\]"'“”‘’%+&#?!›•|]+/).filter(word => word.length > 0);
    }

    function field(weight, text) {
        const words = root.splitWords(text);
        return { weight: weight, words: words, stems: words.map(root.stem), joined: words.join("") };
    }

    function withEnglish(text) {
        const english = root.englishByText[text];
        return english ? text + " " + english : text;
    }

    function prepare(entry) {
        const fields = [root.field(root.weights.title, entry.title)];
        const english = root.englishByText[entry.title];
        if (english)
            fields.push(root.field(root.weights.title, english));
        fields.push(root.field(root.weights.section, root.withEnglish(entry.section ?? "")));
        fields.push(root.field(root.weights.words, entry.kw ?? ""));
        fields.push(root.field(root.weights.options, (entry.options ?? []).map(option => root.withEnglish(option.displayName ?? "")).join(" ")));
        fields.push(root.field(root.weights.page, root.withEnglish(entry.group ?? "")));
        fields.push(root.field(root.weights.key, String(entry.key ?? "").replace(/^custom:(sys|svc)?|windowsPort\./g, "")));
        return { entry: entry, title: root.simplify(entry.title), fields: fields };
    }

    function quality(field, token) {
        const stemmed = root.stem(token);
        let best = 0;
        for (let i = 0; i < field.words.length && best < 1; i++) {
            const word = field.words[i];
            if (word === token || field.stems[i] === stemmed)
                best = 1;
            else if (word.startsWith(token) || word.startsWith(stemmed))
                best = Math.max(best, 0.8);
            else if ((token.length >= 3 || token.charCodeAt(0) > 0x2e80) && word.includes(token))
                best = Math.max(best, 0.25);
        }
        if (best === 0 && token.length >= 5 && field.joined.includes(token))
            best = 0.7;
        return best;
    }

    function scoreWord(item, token) {
        let best = 0;
        item.fields.forEach(field => {
            if (token.length === 1 && field.weight < root.weights.title && token.charCodeAt(0) <= 0x2e80)
                return;
            if (field.weight > best)
                best = Math.max(best, field.weight * root.quality(field, token));
        });
        return best;
    }

    function scoreWords(item, words) {
        let total = 0;
        for (const word of words) {
            const score = root.scoreWord(item, word);
            if (score === 0)
                return 0;
            total += score;
        }
        return total / words.length;
    }

    function scoreTerm(item, term) {
        let best = term.words.length > 0 ? root.scoreWords(item, term.words) : 0;
        term.others.forEach(other => {
            best = Math.max(best, root.scoreWords(item, other.words) * other.factor);
        });
        return best;
    }

    function synonymsFor(phrase) {
        return Synonyms.words[phrase] ?? Synonyms.words[phrase.split(" ").map(root.stem).join(" ")];
    }

    function synonymsOf(phrase, factor) {
        return (root.synonymsFor(phrase) ?? []).map(text => ({ words: root.splitWords(text), factor: factor }));
    }

    function parse(query) {
        const words = root.splitWords(query);
        const terms = [];
        for (let i = 0; i < words.length;) {
            let size = Math.min(4, words.length - i);
            while (size > 1 && !root.synonymsFor(words.slice(i, i + size).join(" ")))
                size--;
            const part = words.slice(i, i + size);
            terms.push({ words: size > 1 ? part.filter(word => !Synonyms.ignored.includes(word)) : part, others: root.synonymsOf(part.join(" "), root.synonymFactor) });
            i += size;
        }
        const useful = terms.filter(term => term.words.length > 1 || !Synonyms.ignored.includes(term.words[0]));
        return useful.length > 0 ? useful : terms;
    }

    function distance(a, b, limit) {
        if (Math.abs(a.length - b.length) > limit)
            return limit + 1;
        let beforeLast = [];
        let last = Array.from({ length: b.length + 1 }, (_, i) => i);
        for (let i = 1; i <= a.length; i++) {
            const row = [i];
            for (let j = 1; j <= b.length; j++) {
                const cost = a[i - 1] === b[j - 1] ? 0 : 1;
                row[j] = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + cost);
                if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1])
                    row[j] = Math.min(row[j], beforeLast[j - 2] + 1);
            }
            beforeLast = last;
            last = row;
        }
        return last[b.length];
    }

    function vocabulary(items) {
        const known = {};
        items.forEach(item => item.fields.forEach(field => {
            if (field.weight >= root.weights.options)
                field.words.forEach(word => {
                    known[word] = true;
                });
        }));
        Object.keys(Synonyms.words).filter(phrase => !phrase.includes(" ")).forEach(word => {
            known[word] = true;
        });
        return Object.keys(known).filter(word => word.length >= 4);
    }

    function repaired(items, token) {
        const unfinished = token.length >= 3 ? Object.keys(Synonyms.words).filter(phrase => phrase.startsWith(token)) : [];
        if (unfinished.length > 0)
            return unfinished.reduce((list, phrase) => list.concat(root.synonymsOf(phrase, root.synonymFactor)), []);
        if (token.length < 4)
            return [];
        let limit = token.length < 7 ? 1 : 2;
        let closest = [];
        root.vocabulary(items).filter(word => word[0] === token[0]).forEach(word => {
            const whole = root.distance(token, word, limit);
            const start = word.length > token.length ? root.distance(token, word.slice(0, token.length), limit) : whole;
            const found = Math.min(whole, start);
            if (found > limit)
                return;
            if (found < limit) {
                limit = found;
                closest = [];
            }
            closest.push(word);
        });
        return closest.reduce((list, word) => list.concat([{ words: [word], factor: root.typoFactor }], root.synonymsOf(word, root.typoFactor * root.synonymFactor)), []);
    }

    function search(items, query) {
        const terms = root.parse(query);
        if (terms.length === 0)
            return [];
        terms.forEach(term => {
            if (term.words.length === 1 && !items.some(item => root.scoreTerm(item, term) > 0))
                term.others = root.repaired(items, term.words[0]);
        });

        const phrase = root.splitWords(query).join(" ");
        const found = [];
        items.forEach((item, index) => {
            let total = 0;
            for (const term of terms) {
                const score = root.scoreTerm(item, term);
                if (score === 0)
                    return;
                total += score;
            }
            const title = item.fields[0].words.join(" ");
            const bonus = title === phrase ? 60 : title.startsWith(phrase + " ") ? 30 : (" " + title + " ").includes(" " + phrase + " ") ? 15 : 0;
            found.push({ entry: item.entry, index: index, score: total / terms.length + bonus - Math.min(title.length, 60) / 20 - (item.blocked ? root.blockedPenalty : 0) });
        });
        found.sort((a, b) => b.score - a.score || a.index - b.index);

        const seen = {};
        return found.filter(result => {
            const key = result.entry.key ?? "";
            if (result.score < found[0].score * root.cutoff || (key !== "" && seen[key]))
                return false;
            seen[key] = true;
            return true;
        }).map(result => result.entry);
    }
}
