import { ChangeDetectionStrategy, Component } from '@angular/core'
import { ActivatedRoute } from '@angular/router'
import { ClockDetailGQL, ClockDetailQuery } from '@app/generated/civic.apollo'
import { Observable } from 'rxjs'
import { filter, map, switchMap } from 'rxjs/operators'

@Component({
  selector: 'cvc-clocks-detail',
  templateUrl: './clocks-detail.component.html',
  styleUrls: ['./clocks-detail.component.less'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  standalone: false,
})
export class ClocksDetailComponent {
  // wrapped so the template can tell "still loading" from "no such clock"
  result$: Observable<{ clock: ClockDetailQuery['clock'] }>

  constructor(route: ActivatedRoute, gql: ClockDetailGQL) {
    this.result$ = route.params.pipe(
      switchMap(
        (params) => gql.watch({ clockId: +params.clockId }).valueChanges
      ),
      filter(({ loading, data }) => !loading && !!data),
      map(({ data }) => ({ clock: data.clock }))
    )
  }
}
