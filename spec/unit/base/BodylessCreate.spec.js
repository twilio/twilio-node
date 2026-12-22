import RestException from "../../../src/base/RestException";
import TwilioServiceException from "../../../src/base/TwilioServiceException";
import Version from "../../../src/base/Version";

describe("createWithoutResponseBody", () => {
  const options = { method: "post", uri: "/RuleExecutions" };
  const headers = { "x-request-id": "test" };

  function setup(statusCode, body) {
    const request = jest.fn().mockResolvedValue({ statusCode, body, headers });
    return { version: new Version({ request }, "v3"), request };
  }

  it.each([200, 202, 204, 299])(
    "preserves HTTP metadata for an empty %i response",
    async (statusCode) => {
      const { version, request } = setup(statusCode, "");
      await expect(
        version.createWithoutResponseBody(options)
      ).resolves.toStrictEqual({
        statusCode,
        headers,
        body: undefined,
      });
      expect(request).toHaveBeenCalledTimes(1);
      expect(request).toHaveBeenCalledWith({
        method: "post",
        uri: "v3/RuleExecutions",
      });
    }
  );

  it("returns void even when a transport supplies a decoded object", async () => {
    const { version } = setup(202, {});
    const response = await version.createWithoutResponseBody(options);
    expect(response.body).toBeUndefined();
  });

  it.each([199, 300, 302, 500])(
    "rejects an empty %i response",
    async (status) => {
      const { version } = setup(status, "");
      await expect(
        version.createWithoutResponseBody(options)
      ).rejects.toMatchObject({ status });
    }
  );

  it.each([
    [{ status: 400, message: "invalid", code: 1234 }, RestException],
    [
      { status: 422, type: "about:blank", title: "invalid", code: 4321 },
      TwilioServiceException,
    ],
  ])("preserves the provider error for %j", async (error, exception) => {
    const { version } = setup(error.status, JSON.stringify(error));
    const response = version.createWithoutResponseBody(options);
    await expect(response).rejects.toBeInstanceOf(exception);
    await expect(response).rejects.toMatchObject({
      status: error.status,
      code: error.code,
    });
  });

  it.each(["create", "createWithResponseInfo"])(
    "continues parsing JSON 202 responses in %s",
    async (method) => {
      const { version } = setup(202, '{"status":"queued"}');
      const value = await version[method](options);
      expect(method === "create" ? value : value.body).toEqual({
        status: "queued",
      });
      for (const invalid of ["", "{"]) {
        const malformed = setup(202, invalid);
        await expect(malformed.version[method](options)).rejects.toBeInstanceOf(
          SyntaxError
        );
      }
    }
  );
});
