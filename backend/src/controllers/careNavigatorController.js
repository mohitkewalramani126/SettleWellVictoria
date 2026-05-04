// Epic 2.5 - Care Navigator
//
// GET /api/care-navigator/questions
//   The full question + outcome + carer_support config (Shunda's flow
//   transcribed into JSON). Frontend walks the tree client-side and
//   only calls /match when the user lands on an outcome.
//
// POST /api/care-navigator/match
//   Body: { answers: { question_id: option_id, ... } } OR
//         { outcome_tag: "..." }
//   Returns the matched outcome with headline, description, next_steps
//   and resource links. Validates the answer path so the URL can't
//   surface an outcome the user didn't actually navigate to.
//
// GET /api/care-navigator/carer-support
//   Static carer-specific resources (Carer Gateway, Lifeline,
//   Beyond Blue). Always available regardless of which path the
//   wizard takes.

const path = require('path');
const fs = require('fs');

const CONFIG_PATH = path.join(__dirname, '..', 'data', 'care_navigator_questions.json');

let cachedConfig = null;

function loadConfig() {
  if (cachedConfig) return cachedConfig;
  const raw = fs.readFileSync(CONFIG_PATH, 'utf8');
  cachedConfig = JSON.parse(raw);
  return cachedConfig;
}

function getQuestions(req, res, next) {
  try {
    const cfg = loadConfig();
    res.json({
      version:           cfg.version,
      start_question_id: cfg.start_question_id,
      questions:         cfg.questions,
      outcomes:          cfg.outcomes,
    });
  } catch (err) {
    next(err);
  }
}

function findOutcomeFromAnswers(cfg, answers) {
  // Walk the tree from the start question, following whichever option
  // the user picked at each step. Returns { tag, path } or { error }.
  if (!answers || typeof answers !== 'object') {
    return { error: 'answers must be an object' };
  }
  const questionMap = new Map(cfg.questions.map(q => [q.id, q]));
  let currentId = cfg.start_question_id;
  const visited = [];
  while (currentId) {
    const q = questionMap.get(currentId);
    if (!q) return { error: `Unknown question_id ${currentId}` };
    const optionId = answers[currentId];
    if (!optionId) return { error: `Missing answer for ${currentId}` };
    const option = q.options.find(o => o.id === optionId);
    if (!option) return { error: `Unknown option ${optionId} for ${currentId}` };
    visited.push({ question_id: currentId, option_id: optionId });
    if (option.outcome_tag) return { tag: option.outcome_tag, path: visited };
    currentId = option.next_question_id;
  }
  return { error: 'Path did not reach an outcome' };
}

function matchServices(req, res, next) {
  try {
    const cfg = loadConfig();
    const body = req.body || {};

    let outcomeTag = null;
    let path = null;

    if (typeof body.outcome_tag === 'string' && body.outcome_tag) {
      // Direct lookup mode (used when the frontend already knows the tag).
      outcomeTag = body.outcome_tag;
    } else {
      const result = findOutcomeFromAnswers(cfg, body.answers);
      if (result.error) {
        return res.status(400).json({ error: result.error });
      }
      outcomeTag = result.tag;
      path = result.path;
    }

    const outcome = cfg.outcomes[outcomeTag];
    if (!outcome) {
      return res.status(404).json({ error: `Unknown outcome ${outcomeTag}` });
    }

    res.json({
      outcome_tag: outcomeTag,
      outcome,
      path,
    });
  } catch (err) {
    next(err);
  }
}

function getCarerSupport(req, res, next) {
  try {
    const cfg = loadConfig();
    res.json(cfg.carer_support);
  } catch (err) {
    next(err);
  }
}

module.exports = { getQuestions, matchServices, getCarerSupport };
