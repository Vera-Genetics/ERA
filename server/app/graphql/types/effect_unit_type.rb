module Types
  class EffectUnitType < Types::BaseEnum
    value "PERCENT", value: "Percent",
      description: "Relative change against the control, e.g. median lifespan +24%."
    value "PERCENTAGE_POINTS", value: "Percentage Points",
      description: "Absolute difference between two percentages, e.g. survival 40% to 65% is 25 percentage points."
    value "DAYS", value: "Days"
    value "WEEKS", value: "Weeks"
    value "MONTHS", value: "Months",
      description: "Most often epigenetic age: how far a clock moved, in months of the animal's own scale."
    value "YEARS", value: "Years"
    value "FOLD_CHANGE", value: "Fold Change",
      description: "Ratio to control. 1.0 is no change; use Percent for anything that is naturally a percentage."
  end
end
