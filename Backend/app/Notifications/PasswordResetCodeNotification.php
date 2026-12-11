<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class PasswordResetCodeNotification extends Notification
{
    use Queueable;

    public function __construct(
        public readonly string $code,
        public readonly int $expiresInMinutes,
    ) {
    }

    /**
     * @return array<int, string>
     */
    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        return (new MailMessage)
            ->subject("UniStore | رمز استعادة كلمة المرور {$this->code}")
            ->greeting("مرحباً {$notifiable->name}،")
            ->line('رمز التحقق الخاص بك لإعادة تعيين كلمة المرور في UniStore هو:')
            ->line("**{$this->code}**")
            ->line("ينتهي هذا الرمز خلال {$this->expiresInMinutes} دقيقة ولا يمكن استخدامه أكثر من مرة.")
            ->line('Your UniStore password reset verification code is shown above. It expires in '
                .$this->expiresInMinutes.' minutes and can be used only once.')
            ->line('إذا لم تطلب إعادة تعيين كلمة المرور، تجاهل هذه الرسالة.')
            ->salutation('UniStore – Smart University Store');
    }
}