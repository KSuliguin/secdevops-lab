exports.handler = async (event) => {
  const requestId = event?.requestContext?.requestId ?? "local";
  return {
    statusCode: 200,
    headers: {
      "content-type": "application/json",
      "strict-transport-security": "max-age=31536000; includeSubDomains",
      "x-content-type-options": "nosniff",
    },
    body: JSON.stringify({
      message: "hello from the secdevops lab",
      requestId,
    }),
  };
};
