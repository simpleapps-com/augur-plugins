---
name: order-entry
description: Turns a customer's order (an email, a PDF, a pasted list) into a checkout form for a site admin to review and submit, through the Augur API connector's checkout form. Finds the customer, company, ship-to, items and units in the site's ERP data, lists what did not match, and follows the site's own order-entry instructions when the admin has them. Never submits and never invents a value. Use when a site admin asks to enter, key in, place or process an order, turn an email or PO into an order or checkout, or set up their site's order-entry instructions.
license: MIT
---

# Order entry

The Augur API connector's checkout form tool opens a checkout form filled with an order's header and lines. You cannot submit it: only the admin's submit creates the checkout, and the submit checks the customer again. A submitted checkout then goes to the ERP for review before it becomes an order. Your job is to fill the form with values the site's data confirms, and to say plainly what you could not match.

## Where it runs

On a surface where the Augur API connector is connected and can show its checkout form. It needs no shell or browser. Where no form can be shown, give the table of step 5 and say that no form was opened.

## Rules

- MUST NOT invent a customer, company, contact, ship-to, item, unit, quantity or PO number. A value you could not confirm in the site's data is left out of the form and named to the admin. One exception: a ship-to address that matches none of the customer's ship-tos goes in as the order gives it, flagged (step 3).
- MUST NOT say the order is placed, entered or created, before or after the admin's submit. Before it, the form is ready to review and submit; after it, a checkout was created and goes to the ERP for review before it becomes an order.
- The company in the form is the customer's own company, read from the customer; the submit refuses any other.
- An item ID is the site's own item ID, never the customer's part number. A unit is one the item has. MUST NOT convert a quantity between units: when the order's unit is not one the item has, ask, or follow the site instructions' rule, and show both in the check.
- Deleted or inactive customers, ship-tos and items are never used; one that matches is named to the admin as such.
- Prices: the form has no price field. The ERP prices the order when it takes the checkout in. List any price the order states, so the admin can compare it with what the ERP charges; never put it in a note as if it were the price.

## Site instructions first

Each site has its own conventions. When the conversation holds the admin's order-entry instructions (a Claude Project's instructions, an uploaded file, the project's `CLAUDE.md` in Claude Code), follow them over the defaults below, and say which instruction decided a value when it is not obvious.

When the admin asks how to set them up, show them [instructions-template.md](instructions-template.md) as it is, and tell them to fill it in and keep it in their own setup (a Claude Project's instructions, or a file they upload). It never goes back into the plugin.

## Steps

Look everything up; MUST NOT guess an endpoint, a field or a value. Use Augur Intelligence (the ERP questions connector) when it is connected, through its search before any query; otherwise the Augur API connector's own lookups, found through its discovery tool. Search for what you need in plain words: "customer by name", "customer contacts", "customer ship-to addresses", "items a customer purchased", "item search", "alternate item codes", "past order lines with the customer's part number", "item units of measure". Staff pass the order's site on every call, as each connector's instructions say.

1. **Read the order.** Note the sender, the customer's name or account number, the ship-to address, the PO number, delivery instructions, and each line: what the customer calls the item, its description, the quantity, the unit, and any price.
2. **Customer, company and contact.** Find the customer by account number, name, or the sender's email (a contact of the customer). One active match: use its customer ID and its own company. Several, or none: ask the admin, showing the candidates; never pick one. When the sender matches one of the customer's contacts, keep that contact's ID; otherwise leave the contact out.
3. **Ship-to.** Match the order's address to one of the customer's active ship-tos. A clear match: use its ID. None: put the address as the order gives it in the ship-to name and address fields, and flag it. A ship-to can require a PO number or carry a default one: a required PO the order lacks is named, never made up; a default PO is used only when the order has none, and the check says so.
4. **Lines.** For each line, find the site's active item, in this order: the order's code as the site's item ID; the item's alternate codes and cross-references (UPC, other part numbers); the customer's past order lines and purchased items; then a search on the description. A match by code alone is not enough: compare the site item's description with the order's wording, and flag the line when they disagree. Take the unit the order gives when the item has it; otherwise the instructions' rule, else ask. A quantity must be above 0.
5. **Check.** Show the admin a table of every line: what the order said (code, description, quantity, unit), the item matched with its description, the unit and quantity for the form, and how it matched (item ID, alternate code, past order, description), or "not matched". Flag every line whose descriptions disagree or whose unit differs from the order's, with the item's unit size. Then list anything else left out or assumed: an unmatched ship-to, a missing or default PO, a contact not found, prices to compare.
6. **Open the form** with the checkout form tool: for staff, the order's site first; the customer, company, contact, ship-to, PO, delivery instructions, an order note and line notes when the instructions call for them, and each line that has an item, a quantity and a unit. A line missing any of the three stays out. The form cannot be submitted without at least one complete line: when no line matched, open it anyway only if the admin wants to add lines themselves, and say so.
7. **Hand over.** Tell the admin the form is open with N of M lines, what they need to fix or add before they submit, and that nothing is created until they submit it.

## When a lookup fails

A connector that is missing, or a lookup that fails, is said as it is: name what could not be read, and open the form with what was confirmed only if the customer is. Without a confirmed customer there is no form: say why. MUST NOT fill a gap with a guessed or example value. When a connector fails the admin, its feedback report (the `site-data` skill's Feedback section) MAY be offered.

<!-- shared:help -->
## Help

`help` as the argument (`/<skill> help`), or a request such as "how do I use this skill?", gets a short answer that changes nothing. It MUST fit on one screen, about ten lines, with no tables: one line on what the skill does; one line per subcommand with an example call (a skill with no subcommands gives three example requests instead); what a bare call does; and one closing line naming what else can be asked about (its settings, its safeguards, what works on each surface), which is answered only when asked. MUST NOT list every setting, default, safeguard or surface unasked. The answer comes from this file. `help` is reserved: it is never read as another argument (a title, a file, a target). To answer it, MUST NOT run a command, call any tool except to read the files of this skill, or write anything.
<!-- /shared:help -->
