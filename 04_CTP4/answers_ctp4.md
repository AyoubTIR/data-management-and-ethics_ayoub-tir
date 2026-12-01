# CTP 4 - Short answers

## Ex 1B - Presidio precision note (20 findings checked)
We checked 20 DATE_TIME and 20 PERSON findings. DATE_TIME had a precision of 5% (1/20) because it took order numbers for dates, so we kept it only for agent_notes where agents write birth dates. PERSON had 85% (17/20), but the small English model also missed French first names and Belgian phone numbers, so we added two regex recognizers and after that our checks found no phone, email, IBAN, card, date or first name left in the 422 redacted tickets.

## Ex 2 - What can an analyst still learn about Camille (10423)?
Even with the masked view, an analyst can still find Camille: only 2 rows match C. + c***@orange.fr + FR + 1990s + gold, so she can see that both accounts are the same person and read her full order history (9 orders, about 2068 €) with customer_id. Masking is pseudonymisation, not anonymisation: the data is still personal data and GDPR still applies, so analyst access must stay limited to people who need it.

## Ex 3 - When is an export anonymous enough to leave ShopFast?
A hash without a secret is not enough: with only 600 leaked emails we found 604 people, and with an HMAC key kept outside Git we found 0, but it is still pseudonymised data so GDPR applies. For the export, even with department and decade 675 rows were still unique, we had to go up to country + decade + tier and remove the groups under 5 people (143 rows, 12%). An export can leave ShopFast only when every group has at least 5 people (better 10), there is no direct identifier or key in it, and the Owner and the DPO checked it.
