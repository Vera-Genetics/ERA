import {
  EvidenceDirection,
  EvidenceSignificance,
  Maybe,
} from '@app/generated/civic.apollo'

// The four ERA significances that mean the intervention helped, and the six that mean it did
// harm. 'No Change' and 'No Adverse Effect' are deliberately on opposite sides of that line:
// a result that failed to show a benefit has not shown a harm. The server filters by outcome
// with the same two lists (Constants::POSITIVE_SIGNIFICANCES / NEGATIVE_SIGNIFICANCES).
const BENEFIT = new Set<string>([
  'EXTENDED_LIFESPAN',
  'IMPROVED_FUNCTION',
  'YOUNGER_PROFILE',
  'NO_ADVERSE_EFFECT',
])
const HARM = new Set<string>([
  'SHORTENED_LIFESPAN',
  'IMPAIRED_FUNCTION',
  'OLDER_PROFILE',
  'TUMORIGENIC',
  'TOXIC',
  'LETHAL',
])

// A 'Does Not Support' direction inverts the claim rather than reversing its sign, so it is
// neither: the paper argues against the significance, whatever that significance was.
export function getEvidenceOutcomeColor(
  significance: Maybe<EvidenceSignificance>,
  direction: Maybe<EvidenceDirection>
): string {
  if (!significance) return 'default'
  if (direction === 'DOES_NOT_SUPPORT') return 'orange'
  if (HARM.has(significance)) return 'red'
  if (BENEFIT.has(significance)) return 'green'
  return 'default'
}
