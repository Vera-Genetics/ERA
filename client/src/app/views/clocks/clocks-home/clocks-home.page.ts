import { ChangeDetectionStrategy, Component } from '@angular/core'
import {
  ClockModality,
  ClockRowFieldsFragment,
  ClocksBrowseGQL,
  Maybe,
} from '@app/generated/civic.apollo'
import { BehaviorSubject, combineLatest, Observable } from 'rxjs'
import { isNonNulled } from 'rxjs-etc'
import { filter, map, shareReplay } from 'rxjs/operators'

interface ClockFilters {
  name?: Maybe<string>
  species?: Maybe<string>
  platform?: Maybe<string>
  modality?: Maybe<ClockModality>
  used?: Maybe<boolean>
}

const contains = (value: Maybe<string>, term: Maybe<string>): boolean =>
  !term || (value ?? '').toLowerCase().includes(term.trim().toLowerCase())

const compareText = (a: Maybe<string>, b: Maybe<string>): number =>
  (a ?? '').localeCompare(b ?? '')

// The clock dictionary is a few dozen rows at most, so unlike the other browse tables it is
// loaded once and filtered and sorted here rather than paged from the server.
@Component({
  selector: 'cvc-clocks-home',
  templateUrl: './clocks-home.page.html',
  styleUrls: ['./clocks-home.page.less'],
  changeDetection: ChangeDetectionStrategy.OnPush,
  standalone: false,
})
export class ClocksHomePage {
  filters: ClockFilters = {}
  filterChange$ = new BehaviorSubject<ClockFilters>({})
  modalities = Object.values(ClockModality)

  totalCount$: Observable<number>
  row$: Observable<ClockRowFieldsFragment[]>

  sortByName = (a: ClockRowFieldsFragment, b: ClockRowFieldsFragment) =>
    compareText(a.name, b.name)
  sortByModality = (a: ClockRowFieldsFragment, b: ClockRowFieldsFragment) =>
    compareText(a.modality, b.modality)
  sortBySpecies = (a: ClockRowFieldsFragment, b: ClockRowFieldsFragment) =>
    compareText(a.species, b.species)
  sortByCount = (a: ClockRowFieldsFragment, b: ClockRowFieldsFragment) =>
    a.evidenceItemCount - b.evidenceItemCount

  constructor(gql: ClocksBrowseGQL) {
    const connection$ = gql.watch({ first: 100 }).valueChanges.pipe(
      map(({ data }) => data?.clocks),
      filter(isNonNulled),
      shareReplay({ bufferSize: 1, refCount: true })
    )
    this.totalCount$ = connection$.pipe(map((c) => c.totalCount))
    this.row$ = combineLatest([connection$, this.filterChange$]).pipe(
      map(([c, f]) =>
        c.nodes.filter(
          (clock) =>
            contains(`${clock.name} ${clock.version ?? ''}`, f.name) &&
            contains(clock.platform, f.platform) &&
            contains(clock.species, f.species) &&
            (!f.modality || clock.modality === f.modality) &&
            (f.used === undefined ||
              f.used === null ||
              clock.evidenceItemCount > 0 === f.used)
        )
      )
    )
  }

  onFilter() {
    this.filterChange$.next({ ...this.filters })
  }
}
