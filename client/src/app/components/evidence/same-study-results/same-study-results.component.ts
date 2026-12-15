import { CommonModule } from '@angular/common'
import { Component, Input, OnInit } from '@angular/core'
import { RouterModule } from '@angular/router'
import { CvcEvidenceTagModule } from '@app/components/evidence/evidence-tag/evidence-tag.module'
import { CvcPipesModule } from '@app/core/pipes/pipes.module'
import { getEvidenceOutcomeColor } from '@app/core/utilities/get-evidence-outcome-color'
import {
  SameStudyResultFragment,
  SameStudyResultsGQL,
} from '@app/generated/civic.apollo'
import { PushPipe } from '@ngrx/component'
import { NzCardModule } from 'ng-zorro-antd/card'
import { NzTableModule } from 'ng-zorro-antd/table'
import { NzTagModule } from 'ng-zorro-antd/tag'
import { map, Observable } from 'rxjs'

// ERA keeps one Evidence Item per result, so a study that found a benefit and a harm in the same
// cells is split over two pages. This lists the others, so neither is read as the whole story.
@Component({
  selector: 'cvc-same-study-results',
  templateUrl: './same-study-results.component.html',
  imports: [
    CommonModule,
    RouterModule,
    PushPipe,
    NzCardModule,
    NzTableModule,
    NzTagModule,
    CvcPipesModule,
    CvcEvidenceTagModule,
  ],
})
export class CvcSameStudyResultsComponent implements OnInit {
  @Input({ required: true }) evidenceId!: number
  @Input({ required: true }) sourceId!: number

  results$?: Observable<SameStudyResultFragment[]>
  outcomeColor = getEvidenceOutcomeColor

  constructor(private gql: SameStudyResultsGQL) {}

  ngOnInit() {
    this.results$ = this.gql.watch({ sourceId: this.sourceId }).valueChanges.pipe(
      map(({ data }) =>
        (data?.evidenceItems?.nodes ?? [])
          .filter((e) => e.id !== this.evidenceId)
          .sort((a, b) => a.id - b.id)
      )
    )
  }
}
