import { Component } from '@angular/core'
import { ActivatedRoute } from '@angular/router'
import {
  EvidenceSummaryGQL,
  EvidenceSummaryFieldsFragment,
  EvidenceStatus,
} from '@app/generated/civic.apollo'
import { distinctUntilChanged, map, switchMap } from 'rxjs/operators'
import { Observable } from 'rxjs'

@Component({
    selector: 'cvc-evidence-summary',
    templateUrl: './evidence-summary.page.html',
    styleUrls: ['./evidence-summary.page.less'],
    standalone: false
})
export class EvidenceSummaryPage {
  // a list of one, or empty when there is no such Evidence Item
  evidence$: Observable<EvidenceSummaryFieldsFragment[]>

  statusValues = EvidenceStatus

  constructor(gql: EvidenceSummaryGQL, route: ActivatedRoute) {
    // Follows the route: a link from one Evidence Item to another reuses this component.
    this.evidence$ = route.params.pipe(
      map((params) => +params['evidenceId']),
      distinctUntilChanged(),
      switchMap((evidenceId) => gql.watch({ evidenceId }).valueChanges),
      map(({ data }) => (data?.evidenceItem ? [data.evidenceItem] : []))
    )
  }

  trackById(_: number, evidence: EvidenceSummaryFieldsFragment): number {
    return evidence.id
  }
}
