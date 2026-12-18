import { xmlAdditionalChild } from "./fields.js";
import { isXmlCommentNode, parseXml, type XmlNode } from "./parse.js";
import { serializeXmlElement, type XmlContent, type XmlSerializable } from "./serialize.js";
import { XmlComment } from "./XmlComment.js";

export declare namespace XmlElement {
    interface Fields {
        name: string;
        attributes?: Record<string, string>;
        /** Text content; shorthand for a single leading text segment in `content`. */
        text?: string;
        /** Child elements; shorthand for appending them to `content` after `text`. */
        children?: XmlElement[];
        /** Ordered text segments, comments and child elements. Takes precedence over `text` and `children`. */
        content?: XmlContent[];
    }
}

/** An arbitrary XML element, used to carry child elements the API definition does not know about. */
export class XmlElement implements XmlSerializable {
    public name: string;
    public attributes: Record<string, string>;
    /** Ordered text segments, comments and child elements. */
    public content: XmlContent[];

    constructor({ name, attributes = {}, text, children = [], content }: XmlElement.Fields) {
        this.name = name;
        this.attributes = attributes;
        this.content = content ?? [...(text != null ? [text] : []), ...children];
    }

    /** All text segments of the element joined together, if any. */
    public get text(): string | undefined {
        const segments = this.content.filter((item): item is string => typeof item === "string");
        return segments.length === 0 ? undefined : segments.join("");
    }

    /** The generic child elements, in order. */
    public get children(): XmlElement[] {
        return this.content.filter((item): item is XmlElement => item instanceof XmlElement);
    }

    public static fromXml(xml: string | XmlNode): XmlElement {
        const node = parseXml(xml);
        return new XmlElement({
            name: node.name,
            attributes: { ...node.attributes },
            content: node.content.map((item) =>
                typeof item === "string"
                    ? item
                    : isXmlCommentNode(item)
                      ? new XmlComment(item.comment)
                      : XmlElement.fromXml(item),
            ),
        });
    }

    /** Sets an attribute, replacing any existing value. */
    public setAttribute(name: string, value: string): this {
        this.attributes[name] = value;
        return this;
    }

    /** Appends a text segment after any content added so far. */
    public addText(text: string): this {
        this.content.push(text);
        return this;
    }

    /**
     * Appends a child element (an `XmlElement`, or its name with optional attributes and text) and returns the
     * child, so chained calls add to it: `addChild("Foo").addText("t")` gives `<Foo>t</Foo>`.
     */
    public addChild(child: XmlElement | string, attributes?: Record<string, string>, text?: string): XmlElement {
        const element = xmlAdditionalChild(child, attributes, text);
        this.content.push(element);
        return element;
    }

    /** Appends an XML comment (`<!--text-->`) after any content added so far. */
    public comment(text: string): this {
        this.content.push(new XmlComment(text));
        return this;
    }

    /** Serializes the element, without an XML declaration unless `xmlDeclaration` is `true`. */
    public toXml(xmlDeclaration = false): string {
        return serializeXmlElement({
            name: this.name,
            attributes: Object.entries(this.attributes).map(([name, value]) => ({ name, value })),
            content: this.content,
            xmlDeclaration,
        });
    }

    public toString(): string {
        return this.toXml();
    }
}
