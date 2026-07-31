import { Injectable, Logger } from '@nestjs/common';
import { Cron } from '@nestjs/schedule';
import { MailService } from '../mail/mail.service';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class SubscriptionReminderScheduler {
  private readonly logger = new Logger(SubscriptionReminderScheduler.name);
  private readonly daysBefore = Number(process.env.SUBSCRIPTION_REMINDER_DAYS ?? 7);
  private readonly paymentUrlBase =
    process.env.SUBSCRIPTION_PAYMENT_URL_BASE ??
    'https://checkout.stripe.com/c/pay/cs_test_b1W0FAOFcuOim0mFJkfVrMVXnWFIEmSLaZVCr6vK2IS17VGS9msVg5p1oI#fidnandhYHdWcXxpYCc%2FJ2FgY2RwaXEnKSdicGRmZGhqaWBTZHdsZGtxJz8nZmprcXdqaScpJ2R1bE5gfCc%2FJ3VuWnFgdnFaMDRRS2NMNU4zdVVRTUJnd382fXBUTDFUZGRGcTxhX3ZpPXd8MHA3b30yYjdIT0ZgSjRsZEtgXFx%2FVGlTUWpVSUJ%2Ff2xVNWJLbUxCN2licGl9a0lnNWZOXEg1NUF8ZkN2dn9iJyknY3dqaFZgd3Ngdyc%2FcXdwYCknZ2RmbmJ3anBrYUZqaWp3Jz8nJmNjY2NjYycpJ2lkfGpwcVF8dWAnPydocGlxbFpscWBoJyknYGtkZ2lgVWlkZmBtamlhYHd2Jz9xd3BgeCUl';

  constructor(
    private readonly prisma: PrismaService,
    private readonly mailService: MailService,
  ) {}

  @Cron('0 07 * * *', { timeZone: 'Africa/Tunis' })
  async sendPaymentReminders() {
    if (!Number.isFinite(this.daysBefore) || this.daysBefore < 0) {
      this.logger.warn('Subscription reminder skipped: invalid SUBSCRIPTION_REMINDER_DAYS');
      return;
    }

    const { dayStart, dayEnd } = this.getTargetDayRange(this.daysBefore);

    const subscriptions = await this.prisma.prismaClient.subscription.findMany({
      where: {
        companyId: { not: null },
        currentPeriodEnd: { gte: dayStart, lte: dayEnd },
        OR: [{ paymentStatus: null }, { paymentStatus: { not: 'paid' } }],
      },
      include: {
        company: true,
      },
    });

    if (subscriptions.length === 0) {
      this.logger.log('No subscriptions found for payment reminder window.');
      return;
    }

    for (const subscription of subscriptions) {
      if (!subscription.companyId || !subscription.currentPeriodEnd) {
        continue;
      }

      if (this.isSameDay(subscription.paymentReminderPeriodEnd, subscription.currentPeriodEnd)) {
        continue;
      }

      const owner = await this.prisma.prismaClient.userCompany.findFirst({
        where: {
          companyId: subscription.companyId,
          role: 'owner',
          status: 'active',
        },
        include: { user: true },
      });

      const ownerEmail = owner?.user?.email ?? null;
      if (!ownerEmail) {
        this.logger.warn(`No owner email found for companyId=${subscription.companyId}`);
        continue;
      }

      const paymentLink = this.buildPaymentLink(subscription.id);
      const companyName = subscription.company?.name ?? 'votre compte';

      await this.mailService.sendSubscriptionPaymentReminder(
        ownerEmail,
        companyName,
        subscription.currentPeriodEnd,
        paymentLink,
      );

      await this.prisma.prismaClient.subscription.update({
        where: { id: subscription.id },
        data: {
          paymentReminderSentAt: new Date(),
          paymentReminderPeriodEnd: subscription.currentPeriodEnd,
        },
      });

      this.logger.log(
        `Payment reminder sent to ${ownerEmail} for subscription=${subscription.id}`,
      );
    }
  }

  private getTargetDayRange(daysBefore: number) {
    const target = new Date();
    target.setDate(target.getDate() + daysBefore);

    const dayStart = new Date(target);
    dayStart.setHours(0, 0, 0, 0);

    const dayEnd = new Date(target);
    dayEnd.setHours(23, 59, 59, 999);

    return { dayStart, dayEnd };
  }

  private isSameDay(a?: Date | null, b?: Date | null) {
    if (!a || !b) return false;
    return (
      a.getFullYear() === b.getFullYear() &&
      a.getMonth() === b.getMonth() &&
      a.getDate() === b.getDate()
    );
  }

  private buildPaymentLink(subscriptionId: number) {
    try {
      const url = new URL(this.paymentUrlBase);
      url.searchParams.set('subscriptionId', String(subscriptionId));
      return url.toString();
    } catch (error) {
      const separator = this.paymentUrlBase.includes('?') ? '&' : '?';
      return `${this.paymentUrlBase}${separator}subscriptionId=${subscriptionId}`;
    }
  }
}
