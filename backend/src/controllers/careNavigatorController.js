// Epic 2.5 - Care Navigator
//
// Endpoints planned:
//   GET /api/care-navigator/questions
//     Returns the question set that drives the care matching wizard.
//     Question copy and branching come from Shunda's flow design, so this
//     reads from a JSON config rather than hard-coded routes.
//
//   POST /api/care-navigator/match
//     Body: { answers: { question_id: response, ... }, sa2_code? }
//     Returns matched service categories (in-home support, residential
//     care, community programs, carer support) plus nearest providers
//     when sa2_code is supplied.
//
//   GET /api/care-navigator/carer-support?sa2_code=...
//     Returns carer-specific resources (respite, peer groups, helplines)
//     for users who flag they are caring for someone.
//
// Acceptance criteria (Master Plan Epic 2.5):
//   - Short questionnaire that branches on answers.
//   - Output names a service category in plain language and links to the
//     nearest provider.
//   - Separate carer-support pathway is reachable from any answer set.
//
// Owner: Anmol (API), Shunda (questionnaire flow + plain-language copy),
//        Yash (provider data), Leticia (wizard UI).

async function getQuestions(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.5',
  });
}

async function matchServices(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.5',
    received: req.body || null,
  });
}

async function getCarerSupport(req, res) {
  res.status(501).json({
    error: 'Not implemented',
    epic: '2.5',
    sa2_code: req.query.sa2_code || null,
  });
}

module.exports = { getQuestions, matchServices, getCarerSupport };
