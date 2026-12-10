import Mathlib.Data.Real.Basic

/-!
# RLT-LANYON-001C — semantics of specification assumptions (deep embedding)

A specification assumption is a comparison between two terms; a term is a specification
symbol or a decimal literal `m / 10^s`. `Atom.denoteAll` gives a list of assumptions its
conjunctive meaning over ℝ, exactly as the Racket `'state-assumptions` / `'parameters-assumptions`
lists are read (each element must hold). Hand-written and model-independent; generated files
supply the symbols (`V`), the assumption lists and the binding `V → ℝ`.
-/

namespace RLTValidity

inductive Term (V : Type) where
  | var : V → Term V
  | dec : Int → Nat → Term V     -- the decimal literal m / 10^s, read from the source spelling

inductive Atom (V : Type) where
  | gt : Term V → Term V → Atom V
  | ge : Term V → Term V → Atom V
  | lt : Term V → Term V → Atom V
  | le : Term V → Term V → Atom V

noncomputable def Term.denote {V : Type} (ρ : V → ℝ) : Term V → ℝ
  | .var v => ρ v
  | .dec m s => (m : ℝ) / (10 : ℝ) ^ s

def Atom.denote {V : Type} (ρ : V → ℝ) : Atom V → Prop
  | .gt a b => a.denote ρ > b.denote ρ
  | .ge a b => a.denote ρ ≥ b.denote ρ
  | .lt a b => a.denote ρ < b.denote ρ
  | .le a b => a.denote ρ ≤ b.denote ρ

/-- Conjunction of a list of assumptions, right-nested, without a trailing `True`. -/
def Atom.denoteAll {V : Type} (ρ : V → ℝ) : List (Atom V) → Prop
  | [] => True
  | [a] => a.denote ρ
  | a :: as => a.denote ρ ∧ Atom.denoteAll ρ as

end RLTValidity
