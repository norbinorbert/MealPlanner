/** An error that is reported to the client as a JSON error response. */
export class ApiError extends Error {
  /**
   * @param {number} status HTTP status code.
   * @param {string} code Stable machine-readable error code.
   * @param {string} message Explanation that can be shown to the user.
   */
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function sendError(res, status, code, message) {
  res.status(status).json({ error: { code, message } });
}

/**
 * Express error middleware that turns every failure into a JSON response.
 *
 * Express recognises error middleware by its four parameters, so `next` must
 * stay in the signature even though it is not used.
 */
export function errorHandler(error, req, res, next) {
  if (error instanceof ApiError) {
    sendError(res, error.status, error.code, error.message);
  } else if (error.type === 'entity.parse.failed') {
    sendError(res, 400, 'invalid_request', 'The request body is not valid JSON.');
  } else if (error.type === 'entity.too.large') {
    sendError(res, 413, 'invalid_request', 'The request body is too large.');
  } else {
    console.error(error);
    sendError(res, 500, 'internal_error', 'Unexpected server error.');
  }
}

