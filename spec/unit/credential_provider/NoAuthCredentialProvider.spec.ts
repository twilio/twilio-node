import NoAuthCredentialProvider from "../../../src-legacy/credential_provider/NoAuthCredentialProvider";
import NoAuthStrategy from "../../../src-legacy/auth_strategy/NoAuthStrategy";
import Twilio from "../../../src-legacy";

describe("NoAuthCredentialProvider Constructor", () => {
  const noAuthCredentialProvider =
    new NoAuthCredentialProvider.NoAuthCredentialProvider();

  it("Should have noauth as its authType", () => {
    expect(noAuthCredentialProvider.getAuthType()).toEqual("noauth");
  });

  it("Should return NoAuthStrategy as its auth strategy", () => {
    expect(noAuthCredentialProvider.toAuthStrategy()).toBeInstanceOf(
      NoAuthStrategy
    );
  });
});
