**Context**
Foundational architecture for all OHack products. Decisions made here calcify across the planning tool, the app flow, and future products.

**Done looks like**
- SRD: tenant model, data isolation, billing primitives, role/permission model
- Trade-off doc on Postgres-RLS vs. schema-per-tenant vs. shared-schema
- Migration strategy from current single-tenant code

**Notes**
- Reference: existing EVS multi-tenant work (#24)
- Don't bake monetization in yet — design for it, don't ship it
