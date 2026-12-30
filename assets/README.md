# Assets

## `exclude_accessions.txt`

The default of `--exclude_accessions`: UniProt accessions that variants2uniprot leaves out
of the protein database, one per line. These are the proteins left out of the production
runs because ProtGraph takes very long on their graphs:

| accession | protein |
|---|---|
| `Q8WZ42` | titin |
| `Q8WXI7` | mucin-16 |
| `A0A0A0MRA3`, `A0A0C4DG59`, `A0A1B0GXE3`, `A0AAQ5BIC8`, `H0Y4J7`, `H7C0U7` | further problem cases from the same runs |

**The list is provisional.** It was put together by hand while narrowing down the
proteins that stall ProtGraph, not by a fixed rule (such as a length or runtime limit),
so it may miss slow proteins of other inputs and leaves out proteins someone may need.
Their peptides are missing from the output.

- To keep every protein, pass an empty file: `--exclude_accessions empty.txt`.
- To use your own list, pass it instead; it replaces this one.

Only whole entries can be excluded: isoform accessions such as `P04637-2` are logged by
variants2uniprot and ignored. The file can't hold comments: variants2uniprot logs any line
that is not an accession as rejected.

## `samplesheet.csv`, `schema_input.json`

An example samplesheet for `--input` and the schema it is validated against.
