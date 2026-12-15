module Constants
  TIMESPAN_MAP = {
    "today" => Date.today.to_time,
    "this_week" => 1.week.ago,
    "this_month" => 1.month.ago,
    "this_year" => 1.year.ago,
    "all_time" => DateTime.parse("1970-01-01 00:00:00"),
  }

  SUPPORTED_REFERENCE_BUILDS = [ :GRCh38, :GRCh37, :NCBI36 ]

  DISPLAY_NAME_QUERY = "users.username ILIKE :query OR users.email ILIKE :query OR users.name ILIKE :query"

  # The first six are CIViC's, kept because array-backed enums are stored as the element's
  # index: removing one would renumber every row after it. They are hidden from the curation
  # form instead (see EvidenceState#getTypeOptions). The last four are ERA's.
  EVIDENCE_TYPES = [ :Diagnostic, :Prognostic, :Predictive, :Predisposing, :Functional, :Oncogenic,
                     :Longevity, :Physiology, :Molecular, :Safety ]
  ASSERTION_TYPES = [ :Diagnostic, :Prognostic, :Predictive, :Predisposing, :Oncogenic ]

  EVIDENCE_LEVELS = [ :A, :B, :C, :D, :E ]

  EVIDENCE_DIRECTIONS = [ "Supports", "Does Not Support", "N/A" ]

  EVIDENCE_STATUS = [ "accepted", "submitted", "rejected" ]

  VARIANT_ORIGINS = [ "Somatic", "Rare Germline", "Common Germline", "Unknown", "N/A", "Combined", "Mixed" ]

  SIGNIFICANCES = [
    "Sensitivity/Response",
    "Resistance",
    "Better Outcome",
    "Poor Outcome",
    "Positive",
    "Negative",
    "N/A",
    "Adverse Response",
    "Pathogenic",
    "Likely Pathogenic",
    "Benign",
    "Likely Benign",
    "Uncertain Significance",
    "Reduced Sensitivity",
    "Gain of Function",
    "Loss of Function",
    "Unaltered Function",
    "Neomorphic",
    "Unknown",
    "Dominant Negative",
    "Oncogenic",
    "Likely Oncogenic",
    "Predisposition",
    "Protectiveness",
    "Oncogenicity",
    # --- ERA. Appended for the same reason as the evidence types above. ---------------------
    # Longevity: an endpoint measured in time alive or time healthy.
    "Extended Lifespan",
    "Shortened Lifespan",
    # Physiology: an organ or tissue did more or less of its job.
    "Improved Function",
    "Impaired Function",
    # Molecular: a clock, a methylation pattern or a transcriptome moved.
    "Younger Profile",
    "Older Profile",
    # Shared by the three above, and the value that makes a null result publishable here.
    "No Change",
    # Safety. The reason this list had to grow: nothing in CIViC's vocabulary can say that an
    # intervention killed the animals.
    "Tumorigenic",
    "Toxic",
    "Lethal",
    "No Adverse Effect",
  ]

  # Which ERA significances count as a benefit and which as a harm. The evidence table colours
  # them green and red with the same two lists (evidence-table.component.ts); keep them in step.
  # "No Change" is in neither: a result that showed no benefit has not shown a harm.
  POSITIVE_SIGNIFICANCES = [ "Extended Lifespan", "Improved Function", "Younger Profile", "No Adverse Effect" ]
  NEGATIVE_SIGNIFICANCES = [ "Shortened Lifespan", "Impaired Function", "Older Profile", "Tumorigenic", "Toxic", "Lethal" ]

  THERAPY_INTERACTION_TYPES = [ "Combination", "Sequential", "Substitutes" ]

  # --- ERA ---------------------------------------------------------------------------------
  # The age or state of the system the intervention acted on. Stored on evidence_items; species
  # and tissue sit beside it as free strings (NCBI Taxonomy / UBERON labels, see CURATION.md).
  AGE_GROUPS = [ "Young", "Aged", "Progeroid", "Injury", "Mixed", "N/A" ]

  # What causal test, if any, the study ran. Cataloguing molecular changes is not the same as
  # showing they cause anything, and "None" is a common, legitimate answer - recording it is what
  # lets a reader sort description from demonstration.
  CAUSAL_TESTS = [ "Rescue", "Dose Response", "Single Factor Dropout", "Independent Replication", "None" ]

  # Where the statement came from. ERA is curated with machine help; this is the column that says
  # so, per item, instead of leaving it to be inferred from a username.
  #
  # Order matters: these map to integers by position, and "Unspecified" must stay at 0 so every
  # row curated before the column existed keeps an honest value rather than being backfilled into
  # a claim nobody made.
  CURATION_ORIGINS = [ "Unspecified", "Human", "Agent Assisted", "Agent Proposed" ]

  # Units an effect size can be reported in. Deliberately short: a long list of units is a long
  # list of ways for two comparable results to end up incomparable. Percent covers most of it.
  EFFECT_UNITS = [ "Percent", "Percentage Points", "Days", "Weeks", "Months", "Years", "Fold Change" ]

  # What one Evidence Item can say about another. Directed: a 2026 paper replicating a 2020 one
  # is a fact about the 2026 paper. Short on purpose - every extra relation is one more thing a
  # curator has to choose between, and three cover what this literature actually does.
  EVIDENCE_RELATIONS = [ "Replicates", "Contradicts", "Supersedes" ]

  # What kind of measurement a clock is. "Epigenetic clock" is used in conversation as though
  # methylation were the only option; ERA's own evidence already includes a transcriptomic age,
  # and a transcriptomic age and a methylation age on the same sample are not the same number.
  CLOCK_MODALITIES = [ "DNA Methylation", "Transcriptomic", "Proteomic", "Composite" ]

  NCCN_GUIDELINES = [
    "Acute Lymphoblastic Leukemia",
    "Acute Myeloid Leukemia",
    "Anal Carcinoma",
    "Bladder Cancer",
    "Bone Cancer",
    "Breast Cancer",
    "Central Nervous System Cancers",
    "Cervical Cancer",
    "Chronic Lymphocytic Leukemia/Small Lymphocytic Lymphoma",
    "Chronic Myeloid Leukemia",
    "Colon/Rectal Cancer",
    "Colon Cancer",
    "Rectal Cancer",
    "Esophageal and Esophagogastric Junction Cancers",
    "Gastric Cancer",
    "Hairy Cell Leukemia",
    "Head and Neck Cancers",
    "Hepatobiliary Cancers",
    "Hodgkin Lymphoma",
    "Kidney Cancer",
    "Malignant Pleural Mesothelioma",
    "Melanoma",
    "Multiple Myeloma/Other Plasma Cell Neoplasms",
    "Multiple Myeloma",
    "Systemic Light Chain Amyloidosis",
    "Waldenström's Macroglobulinemia / Lymphoplasmacytic Lymphoma",
    "Myelodysplastic Syndromes",
    "Myeloproliferative Neoplasms",
    "Neuroendocrine Tumors",
    "Non-Hodgkin's Lymphomas",
    "B-Cell Lymphomas",
    "Primary Cutaneous B-Cell Lymphomas",
    "T-Cell Lymphomas",
    "Non-Melanoma Skin Cancers",
    "Basal Cell Skin Cancer",
    "Dermatofibrosarcoma Protuberans",
    "Merkel Cell Carcinoma",
    "Squamous Cell Skin Cancer",
    "Non-Small Cell Lung Cancer",
    "Occult Primary",
    "Ovarian Cancer",
    "Pancreatic Adenocarcinoma",
    "Penile Cancer",
    "Prostate Cancer",
    "Small Cell Lung Cancer",
    "Soft Tissue Sarcoma",
    "Testicular Cancer",
    "Thymomas and Thymic Carcinomas",
    "Thyroid Carcinoma",
    "Uterine Neoplasms",
    "Vulvar Cancer",
  ]

  AMP_LEVELS = [ "Tier I - Level A", "Tier I - Level B", "Tier II - Level C", "Tier II - Level D", "Tier III", "Tier IV", "Not Applicable" ]

  DB_TYPE_TO_PATH_SEGMENT = {
    "Assertion" => "assertions",
    "EvidenceItem" => "evidence",
    "Feature" => "features",
    "Gene" => "features",
    "Fusion" => "features",
    "Variant" => "variants",
    "Variants::GeneVariant" => "variants",
    "Variants::FactorVariant" => "variants",
    "Variants::FusionVariant" => "variants",
    "Variants::RegionVariant" => "variants",
    "VariantGroup" => "variant-groups",
    "Source" => "sources",
    "MolecularProfile" => "molecular-profiles",
  }

  VALID_VARIANT_COORDINATE_TYPES = [
    Variants::GeneVariant.valid_variant_coordinate_types,
    Variants::FusionVariant.valid_variant_coordinate_types,
  ].flatten

  VALID_EXON_COORDINATE_TYPES = [
    Variants::FusionVariant.valid_exon_coordinate_types,
  ].flatten

  CIVICBOT_USER_ID = 385

  # http://useast.ensembl.org/info/genome/stable_ids/index.html
  ENSEMBL_TRANSCRIPT_ID_FORMAT = /\AENST\d{11}\.\d{1,2}\z/

  REPRESENTATIVE_FUSION_VARIANT_NAME = "Fusion"

  API_HMAC_KEY = ENV["CIVIC_API_HMAC_KEY"] || Rails.application.credentials.api_hmac_key

  APPROVAL_STATUSES =  { "active": "active", "revoked": "revoked", "requires_review": "requires_review" }
end
