public with sharing class FinancialGoalController {
    public class FinancialPlanDTO {
        @AuraEnabled public Id planId;
        @AuraEnabled public String planName;
        @AuraEnabled public String type;
        @AuraEnabled public String status;
        @AuraEnabled public Date startDate;
        @AuraEnabled public Datetime lastUpdatedDate;
        @AuraEnabled public Decimal estimatedSuccessPercent;
        @AuraEnabled public List<FinancialGoalDTO> goals;

        public FinancialPlanDTO(FinancialPlan planRecord) {
            planId = planRecord.Id;
            planName = planRecord.Name;
            type = planRecord.Type;
            status = planRecord.Status;
            startDate = planRecord.StartDate;
            lastUpdatedDate = planRecord.LastModifiedDate;
            estimatedSuccessPercent = planRecord.EstimatedSuccessPercent;
            goals = new List<FinancialGoalDTO>();
        }
    }

    public class FinancialGoalDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Decimal targetAmount;
        @AuraEnabled public Decimal actualAmount;
        @AuraEnabled public Date targetDate;

        public FinancialGoalDTO(FinancialGoal record) {
            id = record.Id;
            name = record.Name;
            targetAmount = record.TargetAmount;
            actualAmount = record.ActualAmount;
            targetDate = record.TargetDate;
        }
    }

    public class GoalsByPlanResponse {
        @AuraEnabled public List<FinancialPlanDTO> plans;

        public GoalsByPlanResponse() {
            plans = new List<FinancialPlanDTO>();
        }
    }

    @AuraEnabled(cacheable=true)
    public static GoalsByPlanResponse getGoalsForAccount(Id accountId) {
        GoalsByPlanResponse response = new GoalsByPlanResponse();
        if (accountId == null) {
            return response;
        }

        List<FinancialPlan> plans = [
            SELECT
                Id,
                Name,
                Type,
                Status,
                StartDate,
                LastModifiedDate,
                EstimatedSuccessPercent
            FROM FinancialPlan
            WHERE AccountId = :accountId
            ORDER BY Name ASC
        ];

        Map<Id, FinancialPlanDTO> plansById = new Map<Id, FinancialPlanDTO>();
        for (FinancialPlan plan : plans) {
            FinancialPlanDTO dto = new FinancialPlanDTO(plan);
            response.plans.add(dto);
            plansById.put(plan.Id, dto);
        }

        if (plansById.isEmpty()) {
            return response;
        }

        List<FinancialGoal> goals = [
            SELECT
                Id,
                Name,
                TargetAmount,
                ActualAmount,
                TargetDate,
                FinancialPlanId
            FROM FinancialGoal
            WHERE FinancialPlanId IN :plansById.keySet()
            ORDER BY TargetDate ASC NULLS LAST, CreatedDate DESC
            LIMIT 200
        ];

        for (FinancialGoal goal : goals) {
            FinancialPlanDTO planDto = plansById.get(goal.FinancialPlanId);
            if (planDto != null) {
                planDto.goals.add(new FinancialGoalDTO(goal));
            }
        }

        return response;
    }
}
