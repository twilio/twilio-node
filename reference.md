# Reference
## Oauth
<details><summary><code>client.oauth.<a href="/src/api/resources/oauth/client/Client.ts">createOauth2Token</a>({ ...params }) -> TwilioCore.V2Oauth2TokenResponse</code></summary>
<dl>
<dd>

#### 🔌 Usage

<dl>
<dd>

<dl>
<dd>

```typescript
await client.oauth.createOauth2Token({
    grant_type: "client_credentials",
    client_id: "OQ7cda1a615f05a95634e643aaaf7081d7",
    client_secret: "sUWblrQ4wx_aYkdAWjHXNvHinynkYOgBoiRyEQUeEntpgDEG47qnBFD98yoEzsTh",
    code: "",
    redirect_uri: "",
    audience: "",
    refresh_token: "refresh_token",
    scope: "scope"
});

```
</dd>
</dl>
</dd>
</dl>

#### ⚙️ Parameters

<dl>
<dd>

<dl>
<dd>

**request:** `TwilioCore.oauth.CreateOauth2TokenRequest` 
    
</dd>
</dl>

<dl>
<dd>

**requestOptions:** `OauthClient.RequestOptions` 
    
</dd>
</dl>
</dd>
</dl>


</dd>
</dl>
</details>

<details><summary><code>client.oauth.<a href="/src/api/resources/oauth/client/Client.ts">fetchOauth2Authorize</a>({ ...params }) -> void</code></summary>
<dl>
<dd>

#### 🔌 Usage

<dl>
<dd>

<dl>
<dd>

```typescript
await client.oauth.fetchOauth2Authorize({
    response_type: "code",
    client_id: "OQ7cda1a615f05a95634e643aaaf7081d7",
    redirect_uri: "www.twilio.com",
    scope: "offline_access",
    state: "xvz",
    code_challenge: "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"
});

```
</dd>
</dl>
</dd>
</dl>

#### ⚙️ Parameters

<dl>
<dd>

<dl>
<dd>

**request:** `TwilioCore.oauth.FetchOauth2AuthorizeRequest` 
    
</dd>
</dl>

<dl>
<dd>

**requestOptions:** `OauthClient.RequestOptions` 
    
</dd>
</dl>
</dd>
</dl>


</dd>
</dl>
</details>

