import { CommonModule } from '@angular/common'
import { NgModule } from '@angular/core'
import { FormsModule } from '@angular/forms'
import { RouterModule, Routes } from '@angular/router'
import { CvcEvidenceTableModule } from '@app/components/evidence/evidence-table/evidence-table.module'
import { CvcClearableInputFilterModule } from '@app/components/shared/clearable-input-filter/clearable-input-filter.module'
import { CvcLinkTagModule } from '@app/components/shared/link-tag/link-tag.module'
import { CvcSectionNavigationModule } from '@app/components/shared/section-navigation/section-navigation.module'
import { CvcPipesModule } from '@app/core/pipes/pipes.module'
import { PushPipe } from '@ngrx/component'
import { NzCardModule } from 'ng-zorro-antd/card'
import { NzDescriptionsModule } from 'ng-zorro-antd/descriptions'
import { NzEmptyModule } from 'ng-zorro-antd/empty'
import { NzGridModule } from 'ng-zorro-antd/grid'
import { NzIconModule } from 'ng-zorro-antd/icon'
import { NzPageHeaderModule } from 'ng-zorro-antd/page-header'
import { NzSelectModule } from 'ng-zorro-antd/select'
import { NzTableModule } from 'ng-zorro-antd/table'
import { NzTagModule } from 'ng-zorro-antd/tag'
import { NzTypographyModule } from 'ng-zorro-antd/typography'
import { ClocksDetailComponent } from './clocks-detail/clocks-detail.component'
import { ClocksHomePage } from './clocks-home/clocks-home.page'

const routes: Routes = [
  { path: '', redirectTo: 'home', pathMatch: 'full' },
  { path: 'home', component: ClocksHomePage, data: { breadcrumb: 'Home' } },
  {
    path: ':clockId',
    component: ClocksDetailComponent,
    data: { breadcrumb: 'DISPLAYNAME' },
  },
]

@NgModule({
  declarations: [ClocksHomePage, ClocksDetailComponent],
  imports: [
    CommonModule,
    FormsModule,
    PushPipe,
    RouterModule.forChild(routes),

    NzCardModule,
    NzDescriptionsModule,
    NzEmptyModule,
    NzGridModule,
    NzIconModule,
    NzPageHeaderModule,
    NzSelectModule,
    NzTableModule,
    NzTagModule,
    NzTypographyModule,

    CvcClearableInputFilterModule,
    CvcEvidenceTableModule,
    CvcLinkTagModule,
    CvcPipesModule,
    CvcSectionNavigationModule,
  ],
})
export class ClocksModule {}
