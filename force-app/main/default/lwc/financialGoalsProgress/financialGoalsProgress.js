import { LightningElement, api, wire } from 'lwc';
import getGoalsForAccount from '@salesforce/apex/FinancialGoalController.getGoalsForAccount';

const CURRENCY_FORMATTER = new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: 'USD',
    maximumFractionDigits: 0
});
const PLANNING_TOOL_URL = 'https://storm-dadd5b136b932d.lightning.force.com/c/ConfiguredHotspotsApp.app?pscId=a8QKj000000qrNcMAI';

export default class FinancialGoalsProgress extends LightningElement {
    @api recordId;

    plans = [];
    selectedPlanId;
    errorMessage;
    isLoading = true;

    @wire(getGoalsForAccount, { accountId: '$recordId' })
    wiredGoals({ data, error }) {
        this.isLoading = false;
        if (data) {
            this.errorMessage = undefined;
            const planRows = this.toArray(data?.plans).length > 0
                ? this.toArray(data?.plans)
                : this.toArray(data).length > 0
                  ? [{
                        planId: 'legacy-plan',
                        planName: 'Financial Plan',
                        goals: this.toArray(data)
                    }]
                  : [];

            const formattedPlans = [];
            for (const planRow of planRows) {
                const formattedGoals = [];
                for (const goalRow of this.toArray(planRow?.goals)) {
                    formattedGoals.push(this.formatGoal(goalRow));
                }

                formattedPlans.push({
                    ...planRow,
                    planId: planRow?.planId || `plan-${formattedPlans.length}`,
                    planName: planRow?.planName || 'Untitled Plan',
                    estimatedSuccessPercent: Number(planRow?.estimatedSuccessPercent) || 0,
                    goals: formattedGoals,
                    hasGoals: formattedGoals.length > 0
                });
            }

            this.plans = formattedPlans;
            this.selectedPlanId = this.plans.length > 0 ? this.plans[0].planId : undefined;
            return;
        }

        this.plans = [];
        this.selectedPlanId = undefined;
        this.errorMessage = this.normalizeError(error);
    }

    get hasPlans() {
        return this.plans.length > 0;
    }

    get selectedPlan() {
        if (!this.selectedPlanId) {
            return undefined;
        }
        return this.plans.find((plan) => plan.planId === this.selectedPlanId);
    }

    get selectedGoals() {
        return this.selectedPlan?.goals || [];
    }

    get hasGoals() {
        return this.selectedGoals.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.errorMessage && this.hasPlans && !this.hasGoals;
    }

    get showNoPlansState() {
        return !this.isLoading && !this.errorMessage && !this.hasPlans;
    }

    get goalsTitle() {
        return `Financial Goals (${this.selectedGoals.length})`;
    }

    get selectedPlanSuccessLabel() {
        if (!this.selectedPlan) {
            return '';
        }
        return `${Math.round(this.selectedPlan.estimatedSuccessPercent)}%`;
    }

    handlePlanTabActive(event) {
        this.selectedPlanId = event.target.value;
    }

    toArray(value) {
        return Array.isArray(value) ? value : [];
    }

    handleOpenPlanningTool() {
        window.open(PLANNING_TOOL_URL, '_blank');
    }

    formatGoal(goal) {
        const targetAmount = Number(goal.targetAmount) || 0;
        const actualAmount = Number(goal.actualAmount) || 0;
        const rawPercent = targetAmount > 0 ? (actualAmount / targetAmount) * 100 : 0;
        const progressPercent = Math.max(0, Math.min(100, Math.round(rawPercent)));
        const remainingAmount = Math.max(0, targetAmount - actualAmount);
        const isComplete = targetAmount > 0 && actualAmount >= targetAmount;
        const statusLabel = this.getStatusLabel(rawPercent);

        return {
            ...goal,
            targetAmount,
            actualAmount,
            progressPercent,
            remainingAmount,
            isComplete,
            cardClass: `goal-card slds-box slds-theme_default ${this.getCardToneClass(statusLabel)}`,
            targetAmountFormatted: CURRENCY_FORMATTER.format(targetAmount),
            actualAmountFormatted: CURRENCY_FORMATTER.format(actualAmount),
            statusLabel
        };
    }

    getStatusLabel(rawPercent) {
        if (rawPercent >= 100) {
            return 'Ahead';
        }
        if (rawPercent >= 50) {
            return 'On Track';
        }
        return 'Low';
    }

    getCardToneClass(statusLabel) {
        if (statusLabel === 'Ahead') {
            return 'tone-ahead';
        }
        if (statusLabel === 'On Track') {
            return 'tone-on-track';
        }
        return 'tone-low';
    }

    normalizeError(error) {
        if (!error) {
            return 'An unknown error occurred while loading financial goals.';
        }

        if (Array.isArray(error.body)) {
            return error.body.map((entry) => entry.message).join(', ');
        }

        return error.body?.message || error.message || 'An unknown error occurred while loading financial goals.';
    }
}