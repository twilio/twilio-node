import ClientCredentialProvider from "../../../src-legacy/credential_provider/ClientCredentialProvider";
import TokenAuthStrategy from "../../../src-legacy/auth_strategy/TokenAuthStrategy";

describe("ClientCredentialProvider Constructor", () => {
  const clientCredentialProvider =
    new ClientCredentialProvider.ClientCredentialProviderBuilder()
      .setClientId("clientId")
      .setClientSecret("clientSecret")
      .build();

  it("Should have client-credentials as its authType", () => {
    expect(clientCredentialProvider.getAuthType()).toEqual(
      "client-credentials"
    );
  });

  it("Should return TokenAuthStrategy as its auth strategy", () => {
    expect(clientCredentialProvider.toAuthStrategy()).toBeInstanceOf(
      TokenAuthStrategy
    );
  });
});
