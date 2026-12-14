import { EvidenceLevel } from '@app/generated/civic.apollo'

// ERA's A to E ranks what was actually measured, not how many patients were in a trial. The
// wording follows CURATION.md, which is the specification; a clock reversal with no functional
// readout is a D however large the study was.
const levelDescriptions = new Map<EvidenceLevel, string>([
  [EvidenceLevel.A, 'Human Trial, Functional Endpoint'],
  [EvidenceLevel.B, 'Human, Surrogate or Safety'],
  [EvidenceLevel.C, 'Mammal In Vivo, Functional'],
  [EvidenceLevel.D, 'Molecular Only, or In Vitro'],
  [EvidenceLevel.E, 'Inferential'],
])

export function formatEvidenceLevelEnum(value: EvidenceLevel): string {
  const desc = levelDescriptions.get(value)
  return desc ? desc : ''
}
