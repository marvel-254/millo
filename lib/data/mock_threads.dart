import '../models/thread.dart';

Thread get samRivera => Thread(
      id: 'sam-rivera',
      senderName: 'Sam Rivera',
      subject: 'Lease renewal: Suite 4B',
      time: '10:42',
      unread: true,
      messages: const [
        Message(
          body: 'Hi Maya, the landlord sent the updated lease for Suite 4B. '
              'Could you sign the PDF before Friday? I need it back today if possible.',
          fromMe: false,
          time: '9:12',
        ),
        Message(
          body: 'Happy to. I will review it this afternoon and send it back tonight.',
          fromMe: true,
          time: '9:20',
        ),
        Message(
          body: 'Also, can you confirm that the parking space is included?',
          fromMe: false,
          time: '9:31',
        ),
      ],
    );

Thread get hannahBrooks => Thread(
      id: 'hannah-brooks',
      senderName: 'Hannah Brooks',
      subject: 'Re: Team lunch next Tuesday',
      time: '9:18',
      unread: false,
      messages: const [
        Message(
          body: 'The kitchen is confirmed for 18 people on Tuesday at 12:30.',
          fromMe: false,
          time: '8:40',
        ),
        Message(
          body: 'That works. I will invite the group.',
          fromMe: true,
          time: '8:52',
        ),
        Message(
          body: 'Great, thanks.',
          fromMe: false,
          time: '9:18',
        ),
      ],
    );

Thread get stripePayout => Thread(
      id: 'stripe-payout',
      senderName: 'Stripe',
      subject: 'Payout of \$4,280.00 on the way',
      time: 'Yesterday',
      unread: false,
      messages: const [
        Message(
          body: 'Your weekly transfer of \$4,280.00 will arrive tomorrow.',
          fromMe: false,
          time: 'Yesterday',
        ),
        Message(
          body: 'Thanks for the confirmation.',
          fromMe: true,
          time: 'Yesterday',
        ),
      ],
    );

Thread get kilimaniListing => Thread(
      id: 'kilimani-listing',
      senderName: 'Nairobi Property Group',
      subject: 'New listing: Kilimani',
      time: 'Mon',
      unread: true,
      messages: const [
        Message(
          body: 'A three-bedroom apartment in Kilimani is now available. '
              'Viewings are open this week.',
          fromMe: false,
          time: 'Mon',
        ),
      ],
    );

Thread get q3Roadmap => Thread(
      id: 'q3-roadmap',
      senderName: 'Omix Systems',
      subject: 'Q3 roadmap review',
      time: 'Sun',
      unread: false,
      messages: const [
        Message(
          body: 'The Q3 roadmap review is scheduled for Thursday at 10:00.',
          fromMe: false,
          time: 'Sun',
        ),
        Message(
          body: 'I will be there.',
          fromMe: true,
          time: 'Sun',
        ),
      ],
    );

List<Thread> get mockThreads => [
      samRivera,
      hannahBrooks,
      stripePayout,
      kilimaniListing,
      q3Roadmap,
    ];