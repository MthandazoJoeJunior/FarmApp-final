# Reference documents (not committed)

The Seed Co PDFs used as the primary source for crop content are kept here locally
but are **git-ignored**: they are third-party copyrighted material (about 42 MB).
Ask the project owner for a copy and place them here with these exact names, because
`assets/data/crops.json` cites them by file name and PDF page number:

| File | Document |
|---|---|
| `Agronomy-Manual.pdf` | Seed Co Farmers Guide – Grain Crops (94 pages) |
| `Seedco.pdf` | Seed Co Maize Growers Guide (19 pages) |
| `Maize Disease.pdf` | Maize Diseases and Nutrient Deficiencies – A Farmer's Guide |
| `Sugar beans.pdf` | Sugar Bean Agronomy Manual (Seed Co) |
| `wheat.pdf` | Seed Co Wheat Growers Guide (10 pages) |
| `wheat 2.pdf` | Seed Co wheat variety brochure (2 pages) |

Page numbers in `crops.json` are **PDF page numbers** (the page index shown by a PDF viewer),
not the number printed at the bottom of the page. In `Agronomy-Manual.pdf` the printed number
is usually one lower than the PDF page.

Some pages of `Agronomy-Manual.pdf` use a font whose text cannot be copied cleanly
(digits come out as letters). Values taken from those pages are marked
`"needs_agronomist_review": true` in `crops.json` and must be checked against the printed page.

Do not copy photos from these documents into the app without written permission from Seed Co.
