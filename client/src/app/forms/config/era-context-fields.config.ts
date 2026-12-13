import { AgeGroup, CausalTest } from '@app/generated/civic.apollo'
import { FormlyFieldConfig } from '@ngx-formly/core'

// The four fields ERA adds to every Evidence Item.
//
// CIViC has no use for them. ERA cannot say anything without them: "OSK
// rejuvenates" is not yet a claim, because it does not say in which organism,
// in which tissue, at what age, or whether the study did anything to show the
// effect was caused rather than merely observed. These are filters readers
// will reach for first, not metadata.
//
// Shared by the submit and the revise form so the two cannot drift apart.
export const eraContextFields: FormlyFieldConfig[] = [
  {
    key: 'species',
    type: 'base-input',
    props: {
      label: 'Species',
      required: true,
      placeholder: 'Mus musculus',
      tooltip:
        'NCBI Taxonomy scientific name of the organism the intervention acted on, e.g. Mus musculus, Homo sapiens, Nothobranchius furzeri. Never leave blank: "it is always in mice" is the first thing a reader wants to check.',
    },
  },
  {
    key: 'tissue',
    type: 'base-input',
    props: {
      label: 'Tissue',
      required: true,
      placeholder: 'retina',
      tooltip:
        'UBERON label for the tissue or cell type the readout came from, e.g. liver, retina, skeletal muscle. Use "whole organism" for lifespan and other organism-level endpoints. One tissue per Evidence Item: a paper reporting muscle and pancreas is two Evidence Items, so that both can be filtered on.',
    },
  },
  {
    key: 'ageGroup',
    type: 'base-select',
    props: {
      label: 'Age Group',
      required: true,
      placeholder: 'Select an Age Group',
      tooltip:
        'The age or state of the system studied. Where an animal is both aged and injured, record the one the experiment turns on.',
      options: [
        { value: AgeGroup.Young, label: 'Young' },
        { value: AgeGroup.Aged, label: 'Aged' },
        { value: AgeGroup.Progeroid, label: 'Progeroid' },
        { value: AgeGroup.Injury, label: 'Injury' },
        { value: AgeGroup.Mixed, label: 'Mixed' },
        { value: AgeGroup.Na, label: 'N/A' },
      ],
    },
  },
  {
    key: 'causalTest',
    type: 'base-select',
    props: {
      label: 'Causal Test',
      required: true,
      placeholder: 'Select a Causal Test',
      tooltip:
        'What the study did to show the effect was caused by the intervention rather than merely accompanying it. "None" is a legitimate and common answer, and recording it honestly is the point: it is what lets a reader sort description from demonstration.',
      options: [
        {
          value: CausalTest.Rescue,
          label: 'Rescue — withdrawn or blocked, effect went away',
        },
        {
          value: CausalTest.DoseResponse,
          label: 'Dose Response — effect tracked dose, duration or cycles',
        },
        {
          value: CausalTest.SingleFactorDropout,
          label:
            'Single Factor Dropout — factors removed to show which are required',
        },
        {
          value: CausalTest.IndependentReplication,
          label:
            'Independent Replication — another strain, model or laboratory',
        },
        {
          value: CausalTest.None,
          label: 'None — observational or single-condition',
        },
      ],
    },
  },
]
