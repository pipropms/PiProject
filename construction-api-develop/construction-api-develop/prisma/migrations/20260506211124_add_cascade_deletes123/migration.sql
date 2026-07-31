-- AlterTable
ALTER TABLE "Subscription" ADD COLUMN     "paymentReminderPeriodEnd" TIMESTAMP(3),
ADD COLUMN     "paymentReminderSentAt" TIMESTAMP(3);
