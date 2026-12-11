import RLTDirectional.Generic

/-!
# RLT-LANYON-001F — similarity transfer of kernels, ranks and nilpotency

If `M T = T N` with `T` invertible, then `M` and `N` share kernel dimensions, ranks and the vanishing
of powers, and `ker M` is spanned by the columns of `T` indexed by `ker N`. For an explicit nilpotent
Jordan matrix `N` these are elementary; this file transfers them to `M`.

* `pow_mul_eq_of_mul_eq`: `M^k T = T N^k`.
* `pow_eq_zero_iff_of_similar`: `M^k = 0 ↔ N^k = 0`.
* `ker_eq_span_cols`: `ker M = span {T e_j : j ∈ K}` when `ker N = {u | u j = 0 for j ∉ K}`.
* `finrank_ker_of_similar`, `rank_add_card_of_similar`: `dim ker M = |K|`, `rank M + |K| = m`.
-/

namespace RLTDegenerate

open Matrix RLTHyperbolicity RLTDirectional

variable {m : ℕ}

/-- Column `j` of `T`. -/
def col (T : Matrix (Fin m) (Fin m) ℝ) (j : Fin m) : Fin m → ℝ := fun i => T i j

theorem pow_mul_eq_of_mul_eq {M T N : Matrix (Fin m) (Fin m) ℝ} (h : M * T = T * N) (k : ℕ) :
    M ^ k * T = T * N ^ k := by
  induction k with
  | zero => simp
  | succ k ih => rw [pow_succ, Matrix.mul_assoc, h, ← Matrix.mul_assoc, ih, Matrix.mul_assoc, ← pow_succ]

theorem eq_conj_of_mul_eq {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det) (h : M * T = T * N) :
    M = T * N * T⁻¹ := by
  rw [← h, Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hT, Matrix.mul_one]

theorem pow_eq_zero_iff_of_similar {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det)
    (h : M * T = T * N) (k : ℕ) : M ^ k = 0 ↔ N ^ k = 0 := by
  have hk := pow_mul_eq_of_mul_eq h k
  constructor
  · intro h0
    have : T * N ^ k = 0 := by rw [← hk, h0, Matrix.zero_mul]
    calc N ^ k = T⁻¹ * (T * N ^ k) := by rw [← Matrix.mul_assoc, Matrix.nonsing_inv_mul _ hT, Matrix.one_mul]
      _ = 0 := by rw [this, Matrix.mul_zero]
  · intro h0
    rw [eq_conj_of_mul_eq hT hk, h0, Matrix.mul_zero, Matrix.zero_mul]

/-- `M v = 0 ↔ N (T⁻¹ v) = 0`. -/
theorem mulVec_eq_zero_iff_of_similar {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det)
    (h : M * T = T * N) (v : Fin m → ℝ) : M *ᵥ v = 0 ↔ N *ᵥ (T⁻¹ *ᵥ v) = 0 := by
  have hM := eq_conj_of_mul_eq hT h
  have key : M *ᵥ v = T *ᵥ (N *ᵥ (T⁻¹ *ᵥ v)) := by
    rw [hM, Matrix.mulVec_mulVec, Matrix.mulVec_mulVec, Matrix.mul_assoc]
  rw [key]
  constructor
  · intro h0
    have h1 := congrArg (fun x => T⁻¹ *ᵥ x) h0
    simp only [Matrix.mulVec_zero] at h1
    rwa [Matrix.mulVec_mulVec, Matrix.nonsing_inv_mul _ hT, Matrix.one_mulVec] at h1
  · intro h0
    rw [h0, Matrix.mulVec_zero]

theorem mulVec_eq_sum_cols (T : Matrix (Fin m) (Fin m) ℝ) (w : Fin m → ℝ) :
    T *ᵥ w = ∑ j, w j • col T j := by
  funext i
  simp [Matrix.mulVec, dotProduct, col, Finset.sum_apply, mul_comm]

/-- **Explicit kernel.** If `ker N = {u | u j = 0 for j ∉ K}`, then `ker M` is spanned by the columns
of `T` indexed by `K`. -/
theorem ker_eq_span_cols {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det) (h : M * T = T * N)
    (K : Finset (Fin m)) (hN : ∀ u, N *ᵥ u = 0 ↔ ∀ j, j ∉ K → u j = 0) :
    LinearMap.ker (Matrix.mulVecLin M) = Submodule.span ℝ (Set.range fun j : K => col T j) := by
  apply le_antisymm
  · intro v hv
    have hv' : M *ᵥ v = 0 := hv
    have hw := (hN _).1 ((mulVec_eq_zero_iff_of_similar hT h v).1 hv')
    have hvT : v = T *ᵥ (T⁻¹ *ᵥ v) := by
      rw [Matrix.mulVec_mulVec, Matrix.mul_nonsing_inv _ hT, Matrix.one_mulVec]
    rw [hvT, mulVec_eq_sum_cols]
    rw [← Finset.sum_subset (Finset.subset_univ K) (fun j _ hj => by rw [hw j hj, zero_smul])]
    refine Submodule.sum_mem _ fun j hj => Submodule.smul_mem _ _ (Submodule.subset_span ⟨⟨j, hj⟩, rfl⟩)
  · rw [Submodule.span_le]
    rintro _ ⟨⟨j, hj⟩, rfl⟩
    show M *ᵥ col T j = 0
    have he : col T j = T *ᵥ Pi.single j 1 := by
      funext i; simp [col, Matrix.mulVec, dotProduct, Pi.single_apply]
    have hinv : T⁻¹ *ᵥ (T *ᵥ Pi.single j (1 : ℝ)) = Pi.single j 1 := by
      rw [Matrix.mulVec_mulVec, Matrix.nonsing_inv_mul _ hT, Matrix.one_mulVec]
    rw [(mulVec_eq_zero_iff_of_similar hT h _), he, hinv]
    exact (hN _).2 fun i hi => by
      have : i ≠ j := fun e => hi (e ▸ hj)
      simp [this]

/-- **Kernel dimension** `= |K|`. -/
theorem finrank_ker_of_similar {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det) (h : M * T = T * N)
    (K : Finset (Fin m)) (hN : ∀ u, N *ᵥ u = 0 ↔ ∀ j, j ∉ K → u j = 0) :
    Module.finrank ℝ (LinearMap.ker (Matrix.mulVecLin M)) = K.card := by
  rw [ker_eq_span_cols hT h K hN]
  have hli : LinearIndependent ℝ fun j : K => col T j :=
    (cols_linearIndependent (isUnit_iff_ne_zero.mp hT)).comp (fun j : K => (j : Fin m)) Subtype.val_injective
  rw [finrank_span_eq_card hli, Fintype.card_coe]

/-- **Rank–nullity**: `rank M + |K| = m`. -/
theorem rank_add_card_of_similar {M T N : Matrix (Fin m) (Fin m) ℝ} (hT : IsUnit T.det) (h : M * T = T * N)
    (K : Finset (Fin m)) (hN : ∀ u, N *ᵥ u = 0 ↔ ∀ j, j ∉ K → u j = 0) :
    M.rank + K.card = m := by
  rw [← finrank_ker_of_similar hT h K hN, Matrix.rank]
  have := LinearMap.finrank_range_add_finrank_ker (Matrix.mulVecLin M)
  simpa using this

/-- Shifting by a scalar: `A T = T (q I + N)` gives `(A - q I) T = T N`. -/
theorem sub_smul_mul_eq {A T N : Matrix (Fin m) (Fin m) ℝ} {q : ℝ}
    (h : A * T = T * (q • (1 : Matrix (Fin m) (Fin m) ℝ) + N)) :
    (A - q • (1 : Matrix (Fin m) (Fin m) ℝ)) * T = T * N := by
  rw [Matrix.sub_mul, h, Matrix.mul_add, Matrix.smul_mul, Matrix.one_mul, Matrix.mul_smul, Matrix.mul_one]
  abel

/-- Assemble `A R = R B` from column identities. -/
theorem mul_eq_of_cols {A R B : Matrix (Fin m) (Fin m) ℝ}
    (h : ∀ j, A *ᵥ col R j = R *ᵥ (fun i => B i j)) : A * R = R * B := by
  ext i j
  have := congrFun (h j) i
  simpa [Matrix.mulVec, dotProduct, col, Matrix.mul_apply] using this

end RLTDegenerate
