const { test } = require('node:test');
const assert = require('node:assert/strict');
const { parseReadingDocument } = require('../reading-parser.js');

test('extracts a question and its answer while retaining a review warning', () => {
  const result = parseReadingDocument('Task 1\nA passage.\nQuestions 1-1\n1. What is it?\nAnswers\n1. example');
  assert.equal(result.tasks[0].text, 'A passage.');
  assert.equal(result.tasks[0].questions[0].answer, 'example');
  assert.equal(result.recognizedQuestions, 1);
  assert.ok(result.warnings.some(w => w.includes('against the original')));
});

test('missing headings and answers require manual review', () => {
  const result = parseReadingDocument('A passage without recognizable questions.');
  assert.equal(result.tasks.length, 3);
  assert.equal(result.tasks[0].text, 'A passage without recognizable questions.');
  assert.equal(result.recognizedQuestions, 0);
  assert.ok(result.warnings.some(w => w.includes('answer-key heading')));
  assert.ok(result.warnings.some(w => w.includes('Task headings were not recognized')));
});
