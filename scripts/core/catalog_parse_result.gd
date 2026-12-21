class_name CatalogParseResult
extends RefCounted
## The result of CatalogParser.parse() (specs/007-data-layer/data-model.md "CatalogParseResult").

## Best effort, always set; use it for play only when errors is empty.
var catalog: Catalog = Catalog.new()
## English messages, one per problem (specs/007-data-layer/contracts/catalog-format.md).
var errors: PackedStringArray = PackedStringArray()
## The files that could not be used (D1 to D3), so the world's use of the catalog adds no
## follow-up messages for them.
var unusable: PackedStringArray = PackedStringArray()
