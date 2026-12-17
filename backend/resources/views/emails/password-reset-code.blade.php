@component('mail::message')
# مرحباً {{ $name }}،

رمز التحقق الخاص بك لإعادة تعيين كلمة المرور في **UniStore** هو:

@component('mail::panel')
# {{ $code }}
@endcomponent

ينتهي هذا الرمز خلال {{ $expiresInMinutes }} دقيقة، ولا يمكن استخدامه أكثر من مرة.

Your UniStore password reset verification code is shown above. It expires in
{{ $expiresInMinutes }} minutes and can be used only once.

إذا لم تطلب إعادة تعيين كلمة المرور، تجاهل هذه الرسالة ولن يتغيّر حسابك.

@component('mail::button', ['url' => config('app.url')])
فتح UniStore
@endcomponent

شكراً،<br>
UniStore – Smart University Store
@endcomponent
