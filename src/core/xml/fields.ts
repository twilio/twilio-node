import { XmlElement } from "./XmlElement.js";

/**
 * Maps every accepted key of an element's `Fields` to the declared property key: the property key
 * itself and the attribute or element name on the wire (`numDigits` -> `numDigits` or `num_digits`).
 */
export type XmlFieldKeys = Readonly<Record<string, string>>;

const META_KEYS = ["additionalAttributes", "additionalChildren", "content", "xmlContent"];

/**
 * Validates the fields passed to an element's constructor or builder: a key that is neither a declared
 * property nor its wire name throws instead of being silently dropped, and wire names are mapped onto
 * the property they stand for.
 */
export function xmlFields<T extends object>(element: string, fields: T | undefined, keys: XmlFieldKeys): T {
    if (fields == null) {
        return {} as T;
    }
    if (typeof fields !== "object") {
        throw new TypeError(`<${element}> fields must be an object, got ${describe(fields)}`);
    }
    const given = Object.keys(fields);
    let result: Record<string, unknown> | undefined;
    for (const key of given) {
        const mapped = keys[key];
        if (mapped === undefined) {
            if (META_KEYS.includes(key)) {
                continue;
            }
            throw new TypeError(
                `<${element}> has no attribute or child "${key}". Known fields: ${Object.keys(keys)
                    .filter((known) => keys[known] === known)
                    .join(", ")}. Use attribute("${key}", value) for an undeclared attribute.`,
            );
        }
        if (mapped === key) {
            continue;
        }
        if (given.includes(mapped)) {
            throw new TypeError(`<${element}> received "${key}" and "${mapped}" for the same field`);
        }
        const target: Record<string, unknown> = result ?? {
            ...(fields as Record<string, unknown>),
        };
        result = target;
        const value = target[key];
        delete target[key];
        if (value !== undefined) {
            target[mapped] = value;
        }
    }
    return (result ?? fields) as T;
}

/**
 * Resolves the arguments of a child-builder verb (`say("hi")`, `say({ voice })`, `play({ loop: 2 }, url)`)
 * into the child's fields. Text given both ways, or for an element without text content, throws.
 */
export function xmlChildFields<T extends object>(
    element: string,
    fields: string | T | undefined,
    text: unknown,
    textKey: string | undefined,
): T {
    if (typeof fields === "string") {
        if (text !== undefined) {
            throw new TypeError(`<${element}> text was given twice: "${fields}" and "${text}"`);
        }
        return textFields<T>(element, fields, textKey);
    }
    if (fields != null && typeof fields !== "object") {
        throw new TypeError(`<${element}> expects its text or a fields object, got ${describe(fields)}`);
    }
    if (text === undefined) {
        return (fields ?? {}) as T;
    }
    if (typeof text !== "string" && (typeof text !== "object" || text === null)) {
        throw new TypeError(`<${element}> text must be a string, got ${describe(text)}`);
    }
    return { ...(fields ?? {}), ...textFields<T>(element, text, textKey) };
}

function textFields<T extends object>(element: string, text: string | object, textKey: string | undefined): T {
    if (textKey === undefined) {
        throw new TypeError(`<${element}> has no text content; it only takes attributes and children`);
    }
    return { [textKey]: text } as T;
}

/**
 * Resolves the arguments of `addChild`: an element, or the legacy `(name, attributes?, text?)` form that
 * builds one. Anything else throws instead of being rendered as text.
 */
export function xmlAdditionalChild(
    child: XmlElement | string,
    attributes?: Record<string, string>,
    text?: string,
): XmlElement {
    if (child instanceof XmlElement) {
        if (attributes !== undefined || text !== undefined) {
            throw new TypeError("addChild(element) takes no attributes or text; set them on the element");
        }
        return child;
    }
    if (typeof child === "string") {
        if (attributes != null && typeof attributes !== "object") {
            throw new TypeError(`addChild("${child}") attributes must be an object, got ${describe(attributes)}`);
        }
        if (text !== undefined && typeof text !== "string") {
            throw new TypeError(`addChild("${child}") text must be a string, got ${describe(text)}`);
        }
        return new XmlElement({ name: child, attributes: attributes ?? {}, text });
    }
    throw new TypeError(`addChild expects an XmlElement or an element name, got ${describe(child)}`);
}

function describe(value: unknown): string {
    if (value === null) {
        return "null";
    }
    if (Array.isArray(value)) {
        return "an array";
    }
    return typeof value === "object" ? "an object" : `${typeof value} ${JSON.stringify(value)}`;
}
