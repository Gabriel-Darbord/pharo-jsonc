// Put a fault into the library, and see that the check of the edits finds it. The class JSONCPlantedFault
// has the faults. The texts are the first random ones of that check, so it passes on them without a fault.
import { judgeCase, makeCases, randomTexts, requestFor } from './edits.mjs';

const FAULTS = {
  commaAfterRemoval: 'a comma after a removed last member',
  placeInUTF16: 'the place of a character outside the Basic Multilingual Plane',
  quoteInComment: 'a comment that holds a quote',
};
const TEXTS = Number(process.env.FAULT_TEXTS ?? 300);

export function* requests() {
  for (const fault of [undefined, ...Object.keys(FAULTS)]) {
    for (const each of makeCases(randomTexts(TEXTS))) yield { ...requestFor(each), ...(fault && { fault }) };
  }
}

export async function* judge(answers) {
  const results = [];
  for (const fault of [undefined, ...Object.keys(FAULTS)]) {
    let wrong = 0;
    for (const each of makeCases(randomTexts(TEXTS))) {
      const { value: answer, done } = await answers.next();
      if (done) return yield { failure: 'some answers are missing' };
      if (judgeCase(each, answer)) wrong++;
    }
    if (!fault && wrong > 0) yield { failure: `${wrong} texts are wrong without a fault` };
    if (fault && wrong === 0) yield { failure: `nothing finds ${FAULTS[fault]}` };
    if (fault) results.push(`${FAULTS[fault]} found in ${wrong}`);
  }
  return `of ${TEXTS} random texts, ${results.join(', ')}`;
}
