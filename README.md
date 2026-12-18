# Twilio TypeScript Library

[![npm shield](https://img.shields.io/npm/v/twilio)](https://www.npmjs.com/package/twilio)

Generated from twilio/open-api `sdk-release-2026-12-18.1-RC-MAJOR`.

## Table of Contents

- [Documentation](#documentation)
- [Versions](#versions)
- [Installation](#installation)
- [O Auth Feature for Twilio Apis](#o-auth-feature-for-twilio-apis)
- [Docker Image](#docker-image)
- [Getting Help](#getting-help)
- [Reference](#reference)
- [Installing A Pilot Build](#installing-a-pilot-build)
- [Usage](#usage)
- [Authentication](#authentication)
- [Twiml](#twiml)
- [Send An Email](#send-an-email)
- [Webhook Signature Verification](#webhook-signature-verification)
- [Request and Response Types](#request-and-response-types)
- [Exception Handling](#exception-handling)
- [Advanced](#advanced)
  - [Subpackage Exports](#subpackage-exports)
  - [Additional Headers](#additional-headers)
  - [Additional Query String Parameters](#additional-query-string-parameters)
  - [Retries](#retries)
  - [Timeouts](#timeouts)
  - [Aborting Requests](#aborting-requests)
  - [Access Raw Response Data](#access-raw-response-data)
  - [Logging](#logging)
  - [Custom Fetch](#custom-fetch)
  - [Runtime Compatibility](#runtime-compatibility)
- [Contributing](#contributing)

## Documentation


The documentation for the Twilio API can be found [here][apidocs].

The Node library documentation can be found [here][libdocs].

## Versions

`twilio-node` uses a modified version of [Semantic Versioning](https://semver.org) for all changes. [See this document](VERSIONS.md) for details.

### Supported Node.js Versions

This library supports the following Node.js implementations:

- Node.js 20
- Node.js 22
- Node.js 24 (lts)

TypeScript is supported for TypeScript version 2.9 and above.

> **Warning**
> Do not use this Node.js library in a front-end application. Doing so can expose your Twilio credentials to end-users as part of the bundled HTML/JavaScript sent to their browser.

## Installation

```sh
npm i -s twilio
```

## OAuth Feature for Twilio APIs
We are introducing Client Credentials Flow-based OAuth 2.0 authentication.

API examples [here](https://github.com/twilio/twilio-node/blob/main/examples/public_oauth.js)

Organisation API examples [here](https://github.com/twilio/twilio-node/blob/main/examples/orgs_api.js)

## Docker image

The `Dockerfile` present in this repository and its respective `twilio/twilio-node` Docker image are currently used by Twilio for testing purposes only.

## Getting help

If you need help installing or using the library, please check the [Twilio Support Help Center](https://support.twilio.com) first, and [file a support ticket](https://twilio.com/help/contact) if you don't find an answer to your question.

If you've instead found a bug in the library or would like new features added, go ahead and open issues or pull requests against this repo!

## Reference

A full reference for this library is available [here](https://github.com/twilio/twilio-node/blob/HEAD/./reference.md).

## Installing a pilot build

Pilot builds are not published to a public registry, so a registry install command, if one is shown above, fails with "not found". Install the package from the file you were given.


## Usage

Set `TWILIO_API_KEY` and `TWILIO_API_SECRET` in your environment, then create a client and send an SMS. The examples use ESM `import` and top-level `await`, so put them in a `.mjs`/`.mts` file or set `"type": "module"` in your `package.json`.

```ts
import { TwilioApi } from "twilio/core";

// Reads TWILIO_API_KEY and TWILIO_API_SECRET from the environment.
const client = new TwilioApi();

const message = await client.messaging.sendMessage({
    to: "+15558675310",
    from: "+15017122661",
    body: "Hello from Twilio",
});
console.log(message.id);
```

CommonJS works too. Use `require` and call the client inside an `async` function:

```js
const { TwilioApi } = require("twilio/core");

async function main() {
    const client = new TwilioApi();
    const message = await client.messaging.sendMessage({
        to: "+15558675310",
        from: "+15017122661",
        body: "Hello from Twilio",
    });
    console.log(message.id);
}

main();
```


## Authentication

Every endpoint accepts an API key and secret, your Account SID and Auth Token (both sent as HTTP Basic auth), or OAuth client credentials; pass one of them when you create the client, or set the matching environment variables.

### API key and secret (recommended)

Create an API key in the Console ([API keys](https://www.twilio.com/docs/iam/api-keys)) and pass its SID and secret:

```ts
import { TwilioApi } from "twilio/core";

const client = new TwilioApi({
    apiKeyAuth: {
        apiKey: "SKxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
        apiSecret: "your_api_secret",
    },
});

// Or omit apiKeyAuth to read TWILIO_API_KEY and TWILIO_API_SECRET from the environment.
const envClient = new TwilioApi();
```

### OAuth client credentials

Use an [OAuth app](https://www.twilio.com/docs/iam/oauth-apps/account-oauth-apps) for production workloads that need scoped access or short-lived, rotating tokens. The SDK fetches an access token and refreshes it before it expires:

```ts
import { TwilioApi } from "twilio/core";

const client = new TwilioApi({
    oauth: {
        clientId: "OQxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
        clientSecret: "your_client_secret",
    },
});

// Or omit oauth to read OAUTH_CLIENT_ID and OAUTH_CLIENT_SECRET from the environment.
const envClient = new TwilioApi();
```

Basic credentials take precedence over OAuth, even OAuth credentials you pass explicitly: if `TWILIO_API_KEY`/`TWILIO_API_SECRET` or `TWILIO_ACCOUNT_SID`/`TWILIO_AUTH_TOKEN` are set, the SDK uses them instead, so unset them when you switch to OAuth.

### Account SID and Auth Token

Pass your Account SID and Auth Token with `authTokenAuth`:

```ts
import { TwilioApi } from "twilio/core";

const client = new TwilioApi({
    authTokenAuth: {
        accountSid: "ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
        authToken: "your_auth_token",
    },
});

// Or omit authTokenAuth to read TWILIO_ACCOUNT_SID and TWILIO_AUTH_TOKEN from the environment.
const envClient = new TwilioApi();
```

If an API key and an Account SID/Auth Token pair are both set, the SDK uses the API key.


## TwiML

Build TwiML with the typed builders for Voice, Messaging and Fax, then return the XML from your webhook. To run Voice TwiML on a new call, pass the XML to `client.voice.createCall({ twiml })`.

Builder arguments use the SDK's field names; the XML attributes come out in TwiML's camelCase (for example `numDigits`).

### Voice

Answer a call: greet the caller, collect one keypress, and redirect back to `/voice` if nothing is pressed.

```typescript
import { TwilioCore } from "twilio/core";

const response = TwilioCore.twimlVoice.VoiceResponse.builder();
response.say({ voice: "alice", message: "Thanks for calling." });

const gather = response.gather({ input: ["dtmf"], num_digits: 1, action: "/menu" });
gather.say("Press 1 for sales.");

// Runs only if the caller doesn't press anything.
response.redirect("/voice");

console.log(response.toXml());
```

Output (formatted):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Response>
  <Say voice="alice">Thanks for calling.</Say>
  <Gather input="dtmf" action="/menu" numDigits="1">
    <Say>Press 1 for sales.</Say>
  </Gather>
  <Redirect>/voice</Redirect>
</Response>
```

### Messaging

Reply to an incoming message with text and an image.

```typescript
import { TwilioCore } from "twilio/core";

const response = TwilioCore.twimlMessaging.MessagingResponse.builder();
const message = response.message();
message.body("Your order has shipped.");
message.media("https://demo.twilio.com/owl.png");

console.log(response.toXml());
```

Output (formatted):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Response>
  <Message>
    <Body>Your order has shipped.</Body>
    <Media>https://demo.twilio.com/owl.png</Media>
  </Message>
</Response>
```

### Fax

Accept an incoming fax as a PDF and store the media.

```typescript
import { TwilioCore } from "twilio/core";

const response = TwilioCore.twimlFax.FaxResponse.builder();
response.receive({ action: "/fax/received", media_type: "application/pdf", store_media: true });

console.log(response.toXml());
```

Output (formatted):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Response>
  <Receive action="/fax/received" mediaType="application/pdf" storeMedia="true"/>
</Response>
```


## Send an email

Send a transactional email with `emails.sendEmail`. The call returns an operation, not the message: delivery is asynchronous, and `operationId` identifies the send.

```ts
import { TwilioApi } from "twilio/core";

// Reads TWILIO_API_KEY and TWILIO_API_SECRET from the environment.
const client = new TwilioApi();

const operation = await client.emails.sendEmail({
    from: { email: "sender@example.com" },
    envelopes: [{ to: [{ email: "recipient@example.com" }] }],
    subject: "Hello from Twilio",
    content: [{ type: "text/plain", value: "Hello from Twilio" }],
});
console.log(operation.operationId);
```


## Webhook signature verification

Verify before processing. The helper reads the signature and optional algorithm/key-ID headers. Pass parsed form fields (not the URL-encoded body string) and the exact externally visible URL Twilio called, including its query string. For JSON, pass the raw body string; the helper also validates `bodySHA256`. Behind proxies, derive the URL only from trusted proxy configuration. If using key IDs, resolve each ID to its signing key.

```ts
import { webhooks } from "twilio/core";

const valid = await webhooks.WebhooksHelper.verifyRequest(
  request.headers,
  request.body,
  notificationUrl,
  process.env.TWILIO_AUTH_TOKEN!
);
if (!valid) throw new Error("Invalid Twilio signature");
```


## Request and Response Types

The SDK exports all request and response types as TypeScript interfaces. Simply import them with the
following namespace:

```typescript
import { TwilioCore } from "twilio";

const request: TwilioCore.oauth.CreateOauth2TokenRequest = {
    ...
};
```

## Exception Handling

When the API returns a non-success status code (4xx or 5xx response), a subclass of the following error
will be thrown.

```typescript
import { TwilioApiError } from "twilio";

try {
    await client.oauth.createOauth2Token(...);
} catch (err) {
    if (err instanceof TwilioApiError) {
        console.log(err.statusCode);
        console.log(err.message);
        console.log(err.body);
        console.log(err.rawResponse);
    }
}
```

## Advanced

### Subpackage Exports

This SDK supports direct imports of subpackage clients, which allows JavaScript bundlers to tree-shake and include only the imported subpackage code. This results in much smaller bundle sizes.

```typescript
import { OauthClient } from 'twilio/oauth';

const client = new OauthClient({...});
```

### Additional Headers

If you would like to send additional headers as part of the request, use the `headers` request option.

```typescript
import { TwilioApi } from "twilio";

const client = new TwilioApi({
    ...
    headers: {
        'X-Custom-Header': 'custom value'
    }
});

const response = await client.oauth.createOauth2Token(..., {
    headers: {
        'X-Custom-Header': 'custom value'
    }
});
```

### Additional Query String Parameters

If you would like to send additional query string parameters as part of the request, use the `queryParams` request option.

```typescript
const response = await client.oauth.createOauth2Token(..., {
    queryParams: {
        'customQueryParamKey': 'custom query param value'
    }
});
```

### Retries

The SDK is instrumented with automatic retries with exponential backoff. A request will be retried as long
as the request is deemed retryable and the number of retry attempts has not grown larger than the configured
retry limit (default: 2).

A request is deemed retryable when any of the following HTTP status codes is returned:

- [408](https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/408) (Timeout)
- [429](https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/429) (Too Many Requests)
- [5XX](https://developer.mozilla.org/en-US/docs/Web/HTTP/Status#server_error_responses) (All server errors, including 500)


Use the `maxRetries` request option to configure this behavior.

```typescript
const response = await client.oauth.createOauth2Token(..., {
    maxRetries: 0 // override maxRetries at the request level
});
```

### Timeouts

The SDK defaults to a 60 second timeout. Use the `timeoutInSeconds` option to configure this behavior.

```typescript
const response = await client.oauth.createOauth2Token(..., {
    timeoutInSeconds: 30 // override timeout to 30s
});
```

### Aborting Requests

The SDK allows users to abort requests at any point by passing in an abort signal.

```typescript
const controller = new AbortController();
const response = await client.oauth.createOauth2Token(..., {
    abortSignal: controller.signal
});
controller.abort(); // aborts the request
```

### Access Raw Response Data

The SDK provides access to raw response data, including headers, through the `.withRawResponse()` method.
The `.withRawResponse()` method returns a promise that results to an object with a `data` and a `rawResponse` property.

```typescript
const { data, rawResponse } = await client.oauth.createOauth2Token(...).withRawResponse();

console.log(data);
console.log(rawResponse.headers.get('X-My-Header'));
```

### Logging

The SDK supports logging. You can configure the logger by passing in a `logging` object to the client options.

```typescript
import { TwilioApi, logging } from "twilio";

const client = new TwilioApi({
    ...
    logging: {
        level: logging.LogLevel.Debug, // defaults to logging.LogLevel.Info
        logger: new logging.ConsoleLogger(), // defaults to ConsoleLogger
        silent: false, // defaults to true, set to false to enable logging
    }
});
```
The `logging` object can have the following properties:
- `level`: The log level to use. Defaults to `logging.LogLevel.Info`.
- `logger`: The logger to use. Defaults to a `logging.ConsoleLogger`.
- `silent`: Whether to silence the logger. Defaults to `true`.

The `level` property can be one of the following values:
- `logging.LogLevel.Debug`
- `logging.LogLevel.Info`
- `logging.LogLevel.Warn`
- `logging.LogLevel.Error`

To provide a custom logger, you can pass in an object that implements the `logging.ILogger` interface.

<details>
<summary>Custom logger examples</summary>

Here's an example using the popular `winston` logging library.
```ts
import { logging } from "twilio";
import winston from 'winston';

const winstonLogger = winston.createLogger({...});

const logger: logging.ILogger = {
    debug: (msg, ...args) => winstonLogger.debug(msg, ...args),
    info: (msg, ...args) => winstonLogger.info(msg, ...args),
    warn: (msg, ...args) => winstonLogger.warn(msg, ...args),
    error: (msg, ...args) => winstonLogger.error(msg, ...args),
};
```

Here's an example using the popular `pino` logging library.

```ts
import { logging } from "twilio";
import pino from 'pino';

const pinoLogger = pino({...});

const logger: logging.ILogger = {
  debug: (msg, ...args) => pinoLogger.debug(args, msg),
  info: (msg, ...args) => pinoLogger.info(args, msg),
  warn: (msg, ...args) => pinoLogger.warn(args, msg),
  error: (msg, ...args) => pinoLogger.error(args, msg),
};
```
</details>


### Custom Fetch

The SDK provides a low-level `fetch` method for making custom HTTP requests while still
benefiting from SDK-level configuration like authentication, retries, timeouts, and logging.
This is useful for calling API endpoints not yet supported in the SDK.

```typescript
const response = await client.fetch("/v1/custom/endpoint", {
    method: "GET",
}, {
    timeoutInSeconds: 30,
    maxRetries: 3,
    headers: {
        "X-Custom-Header": "custom-value",
    },
});

const data = await response.json();
```

### Runtime Compatibility


The SDK works in the following runtimes:



- Node.js 20+
- Vercel
- Cloudflare Workers
- Deno v1.25+
- Bun 1.0+
- React Native


The client reads default credentials from environment variables through `process.env`, which is only
defined in Node.js-compatible runtimes. To construct the client in runtimes that don't define `process`
(for example Cloudflare Workers or browsers), pass the credentials explicitly or generate the SDK with
`guardProcessEnvAccess: true`.



## Contributing

While we value open-source contributions to this SDK, this library is generated programmatically.
Additions made directly to this library would have to be moved over to our generation code,
otherwise they would be overwritten upon the next generated release. Feel free to open a PR as
a proof of concept, but know that we will not be able to merge it as-is. We suggest opening
an issue first to discuss with us!

On the other hand, contributions to the README are always very welcome!
