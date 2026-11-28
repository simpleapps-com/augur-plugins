# Order-entry instructions for <your site>

Fill in what applies to your site and delete the rest. Keep the filled-in file in your own Claude setup (a Claude Project's instructions, or a file you upload with the order); Claude follows it over its defaults when it turns an order into a checkout form.

## Where orders come from

- Where orders arrive (an inbox, a portal, a fax scan) and in what format (email text, PDF, spreadsheet):
- Anything to ignore in them (signatures, terms, marketing):

## Finding the customer

- How to tell which customer sent the order (sender's email domain, account number in the subject, a name on the PO):
- Customers that order under more than one account, and which account to use:

## Matching items

- How customers name items (their own part numbers, a cross-reference list, the manufacturer's number, descriptions):
- Customers whose part numbers need a rule (a prefix to drop, a list to look up):
- Items that are often substituted or replaced, and by what:

## Ship-to

- The default ship-to when the order gives none:
- How to match an order's address to a ship-to (by name, by street, a store number):

## Units and quantities

- The default unit when the order gives none:
- Units customers write differently from the site (for example "box" for BX, "each" for EA):

## PO number and notes

- What goes in the PO number when the order has none:
- What goes in the order note and line notes (the order's date, the sender, special terms):
- Delivery instructions to add for a customer or ship-to:

## Never

- Things Claude must not do for this site (for example: never use a particular ship-to, never substitute an item):
