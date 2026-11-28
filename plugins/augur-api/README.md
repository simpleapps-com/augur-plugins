# Augur API

Read and manage your site's ERP and e-commerce data, such as items, pricing, customers, and orders, by asking Claude. The plugin connects Claude to the Augur API service, so Claude can look data up across the Augur services and make changes when you ask.

**Who can sign in:** site admins (Super Users) of an Augur site. Claude works on the site you sign in to and sees what your admin account can see.

**Changes are live.** Creating, updating, or deleting a record changes your site's data straight away. Claude tells you exactly what it will change and waits for your yes before each change.

**Orders to checkouts.** Give Claude a customer's order (an email, a PDF, a pasted list) and it fills in a checkout form for you: it finds the customer, ship-to, items and units in your data, lists any line it could not match, and opens the form. Claude cannot submit it; nothing is created until you review the form and submit it, and a submitted checkout goes to your ERP for review before it becomes an order. Your ERP sets the prices. Your site's own rules (how customers name items, default ship-tos and units, what goes in the PO and notes) can go in an instructions file: ask Claude for the order-entry template, fill it in, and keep it in your Claude Project's instructions or upload it with the order.

**Feedback.** When something does not work (an endpoint it cannot find, a wrong result), Claude may offer to send the Augur team a feedback report. It shows you exactly what it will send and sends it only after your yes. A report holds what you asked and what went wrong, never your site's data.

## Install

**claude.ai, Claude Desktop, and Cowork** (Pro, Max, Ultra, Team, or Enterprise plan):

1. Add the `augur` marketplace: **Customize > Plugins > Add > Add marketplace**, then enter `simpleapps-com/augur-plugins`.
2. Install **Augur API** from it.

**Claude Code:**

```
/plugin install augur-api --marketplace simpleapps-com/augur-plugins
```

On Claude Code older than 2.1.275, add the marketplace first with `/plugin marketplace add simpleapps-com/augur-plugins`, then run `/plugin install augur-api@augur`.

## Sign in

The first time you use it, Claude asks you to sign in in your browser with your site and your admin username and password.

- **claude.ai, Desktop, Cowork:** open the plugin's **Connectors** tab and connect it.
- **Claude Code:** run `/mcp`, choose the Augur API server, and follow the sign-in steps.

### Team and Enterprise

Installing the plugin does not add its connector to your organization. Until an Owner adds it, the connector shows as "Not added". Ask an Owner to add it in **Organization settings > Connectors > Add > Custom > Web** with this URL:

```
https://api.augur-mcp.com/mcp
```

Then connect it with your own account from **Customize > Connectors**.

## Privacy

See the [SimpleApps privacy policy](https://www.simpleapps.com/privacy).
