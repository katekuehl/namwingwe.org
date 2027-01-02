import { describe, it, expect, vi, beforeEach, beforeAll } from "vitest";
import { render, screen, fireEvent, waitFor } from "@testing-library/react";
import { Contact } from "./Contact";
import { Newsletter } from "./Newsletter";

const insert = vi.fn();
const toast = vi.fn();

vi.mock("@/integrations/supabase/client", () => ({
  supabase: { from: () => ({ insert }) },
}));
vi.mock("@/hooks/use-toast", () => ({ useToast: () => ({ toast }) }));

beforeAll(() => {
  // framer-motion's whileInView needs this, and jsdom doesn't have it.
  globalThis.IntersectionObserver = class {
    observe() {}
    unobserve() {}
    disconnect() {}
    takeRecords() { return []; }
    root = null;
    rootMargin = "";
    thresholds = [];
  } as unknown as typeof IntersectionObserver;
});

beforeEach(() => {
  insert.mockReset().mockResolvedValue({ error: null });
  toast.mockReset();
});

const fillContact = () => {
  fireEvent.change(screen.getByLabelText(/your name/i), { target: { value: "Amina" } });
  fireEvent.change(screen.getByLabelText(/email/i, { selector: "input[type=email], input#email" }), { target: { value: "amina@example.com" } });
  fireEvent.change(screen.getByLabelText(/message/i), { target: { value: "Hello from Kampala, how can I join?" } });
};

describe("contact form", () => {
  it("sends a normal message", async () => {
    const { container } = render(<Contact />);
    fillContact();
    fireEvent.submit(container.querySelector("form")!);
    await waitFor(() => expect(insert).toHaveBeenCalledTimes(1));
    expect(toast).toHaveBeenCalledWith(expect.objectContaining({ title: "Message sent!" }));
  });

  it("drops a message when the hidden field is filled in", async () => {
    const { container } = render(<Contact />);
    fillContact();
    fireEvent.change(container.querySelector('input[name="website"]')!, { target: { value: "http://spam.example" } });
    fireEvent.submit(container.querySelector("form")!);
    await waitFor(() => expect(toast).toHaveBeenCalledWith(expect.objectContaining({ title: "Message sent!" })));
    expect(insert).not.toHaveBeenCalled();
  });

  it("explains when the limit is reached", async () => {
    insert.mockResolvedValue({ error: { message: "rate_limited: too many messages from this address" } });
    const { container } = render(<Contact />);
    fillContact();
    fireEvent.submit(container.querySelector("form")!);
    await waitFor(() => expect(toast).toHaveBeenCalledWith(expect.objectContaining({ title: "Too many messages" })));
  });
});

describe("newsletter form", () => {
  it("drops a sign-up when the hidden field is filled in", async () => {
    const { container } = render(<Newsletter />);
    const form = container.querySelector("form")!;
    fireEvent.change(form.querySelector('input[type="email"]')!, { target: { value: "reader@example.com" } });
    fireEvent.change(form.querySelector('input[name="website"]')!, { target: { value: "x" } });
    fireEvent.submit(form);
    await waitFor(() => expect(toast).toHaveBeenCalledWith(expect.objectContaining({ title: "You're subscribed!" })));
    expect(insert).not.toHaveBeenCalled();
  });

  it("explains when the limit is reached", async () => {
    insert.mockResolvedValue({ error: { message: "rate_limited: too many sign-ups right now", code: "P0001" } });
    const { container } = render(<Newsletter />);
    const form = container.querySelector("form")!;
    fireEvent.change(form.querySelector('input[type="email"]')!, { target: { value: "reader@example.com" } });
    fireEvent.submit(form);
    await waitFor(() => expect(toast).toHaveBeenCalledWith(expect.objectContaining({ title: "Lots of sign-ups right now" })));
  });
});
