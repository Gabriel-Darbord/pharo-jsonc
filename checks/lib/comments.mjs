// Who owns a comment. This follows docs/editing.md, and shares nothing with the Pharo code.
const LINE_ENDS = { jsonc: /\r\n|\n|\r/g, json5: /\r\n|[\n\r\u2028\u2029]/g };

// Answer the owner of each comment that is directly in this container: an entry, the container itself or null.
export function ownersIn(container, parsed) {
  const { text, comments, language } = parsed;
  const owners = new Map();
  const lineEnds = LINE_ENDS[language === 'json5' ? 'json5' : 'jsonc'];
  const { entries } = container;
  for (let index = 0; index <= entries.length; index++) {
    const previous = entries[index - 1];
    const next = entries[index];
    const from = previous ? previous.end : container.start + 1;
    const to = next ? next.start : container.end - 1;
    const inGap = comments.filter(each => each.start >= from && each.end <= to);
    if (inGap.length === 0) continue;

    // The spaces between the comments, cut at the comma.
    const parts = [];
    let position = from;
    for (const comment of [...inGap, { start: to, end: to }]) {
      for (const [i, spaces] of text.slice(position, comment.start).split(',').entries()) {
        if (i > 0) parts.push({ comma: true });
        parts.push({ lineEnds: (spaces.match(lineEnds) ?? []).length });
      }
      if (comment !== inGap[parts.filter(each => each.comment).length]) break;
      parts.push({ comment });
      position = comment.end;
    }
    const between = (first, last) => parts.slice(first, last).filter(each => 'lineEnds' in each).map(each => each.lineEnds);
    const sameLine = (first, last) => between(first, last).every(count => count === 0);
    parts.forEach((part, i) => {
      if (!part.comment) return;
      const afterComma = !previous || parts.slice(0, i).some(each => each.comma);
      if (sameLine(0, i)) {
        owners.set(part.comment, afterComma && next && sameLine(i, parts.length) ? next : previous ?? container);
      }
    });
    if (next) {
      for (let i = parts.length - 1; i >= 0; i--) {
        if (parts[i].lineEnds > 1) break;
        if (!parts[i].comment) continue;
        if (owners.has(parts[i].comment)) break;
        owners.set(parts[i].comment, next);
      }
    }
  }
  return owners;
}

export const inside = (comments, place) => comments.filter(each => each.start >= place.start && each.end <= place.end);

// The comments that go where this entry goes, in the order of the text.
export function commentsWith(entry, container, parsed) {
  const owners = ownersIn(container, parsed);
  const within = new Set(inside(parsed.comments, entry));
  return parsed.comments.filter(each => within.has(each) || owners.get(each) === entry);
}

// Say in words who owns each comment of a document: an entry with its path, also for a comment between its key
// and its value, a container, or nobody. Paths count from 0.
export function allOwners(parsed) {
  const found = new Map();
  const visit = (container, path, comments) => {
    if (!container.entries || comments.length === 0) return;
    const owners = ownersIn(container, { ...parsed, comments });
    container.entries.forEach((entry, index) => {
      const inEntry = inside(comments, entry);
      if (inEntry.length === 0) return;
      const entryPath = [...path, container.type === 'array' ? index : entry.key];
      for (const each of inEntry) found.set(each, { kind: 'entry', path: entryPath });
      visit(entry.value, entryPath, inside(inEntry, entry.value));
    });
    for (const each of comments) {
      if (found.get(each)?.path.length > path.length) continue;
      const owner = owners.get(each);
      if (!owner) found.set(each, { kind: 'nobody', path });
      else if (owner === container) found.set(each, { kind: 'container', path });
      else found.set(each, { kind: 'entry', path: [...path, container.type === 'array' ? container.entries.indexOf(owner) : owner.key] });
    }
  };
  visit(parsed.root, [], inside(parsed.comments, parsed.root));
  return found;
}
